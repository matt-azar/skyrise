#!/usr/bin/env python3
"""Makes the sounds of the burning tombs, B15: fires, a lid of stone, breath in the dark, and the quiet below.

  tools/audio/finale_b15.py [NAME...]
"""
import sys

from synth import *


def grit(seconds, count, low, high, long=(0.015, 0.06)):
    x = silence(seconds)
    for _ in range(count):
        n = dice.uniform(*long)
        f = dice.uniform(low, high)
        x += mix(seconds, (dice.uniform(0, seconds - n - 0.01), decay(band(noise(n), f * 0.7, f * 1.4), n * 0.4, 0.001), dice.uniform(0.1, 1.0) ** 2))
    return x


def sway(seconds, slow, seed):
    """A strength that wanders and repeats."""
    t = times(seconds) / seconds * 2 * np.pi
    some = np.random.default_rng(seed)
    x = sum(np.sin(t * k + some.uniform(0, 6.28)) / k ** 0.5 for k in range(1, int(slow * seconds) + 1))
    return x / np.abs(x).max()


def grind(seconds, heavy=1.0):
    """Stone dragged over stone, which sticks and gives."""
    t = times(seconds)
    give = np.clip(0.62 + 0.5 * sway(seconds, 2.4, 3) + 0.2 * sway(seconds, 9, 4), 0.05, 1.3)
    x = band(noise(seconds), 38, 120) * 5.5 * heavy * give + band(noise(seconds), 120, 420) * 1.8 * give ** 1.5 + band(noise(seconds), 700, 2100) * 0.32 * give ** 2
    x += grit(seconds, int(75 * seconds), 300, 2200) * 0.55 * give
    return x + 0.35 * np.sin(2 * np.pi * 47 * t + 3 * sway(seconds, 3, 5)) * give * heavy


def loop_b15_fires():
    """Many fires in deep stone, near and far."""
    long = 16.0
    x = band(noise(long), 40, 170) * 3.6 * (0.7 + 0.4 * sway(long, 1.2, 1)) + band(noise(long), 170, 700) * 0.55 * (0.6 + 0.5 * sway(long, 2.5, 2)) + band(noise(long), 1200, 5200) * 0.045 * (0.6 + 0.4 * sway(long, 5, 6))
    x += grit(long, 260, 700, 4200, (0.004, 0.02)) * 0.75 + grit(long, 30, 180, 600, (0.03, 0.10)) * 0.9
    return seamless(room(x, 2.4, 0.3, 3000, False), 1.5), 0.6


def b15_lid():
    """The lid is drawn over. It ends just before it falls into place."""
    long = 7.7
    t = times(long)
    x = grind(long, 1.3) * np.clip(t / 0.5, 0, 1) * np.clip((7.5 - t) / 0.35, 0, 1) * (0.75 + 0.45 * np.sin(np.pi * t / long))
    x += mix(long, (0.02, decay(band(noise(0.6), 40, 300), 0.3, 0.004), 3.0), (4.3, decay(band(noise(0.5), 40, 260), 0.25, 0.004), 2.2))
    return room(x, 1.6, 0.25, 2600), 0.9


def b15_shut():
    """It lies on all four edges."""
    long = 3.6
    boom = decay(sine(slide(58, 31, 1.6), 1.6), 1.1, 0.004)
    x = mix(long, (0.0, boom, 1.6), (0.0, decay(band(noise(1.0), 45, 420), 0.35, 0.002), 2.6), (0.07, decay(band(noise(0.4), 200, 1300), 0.07, 0.001), 0.6))
    x += mix(long, (0.2, grit(1.8, 60, 900, 3400) * np.exp(-times(1.8) * 2.2), 0.28))
    return room(x, 1.1, 0.3, 1400), 0.9


def b15_lie():
    """Cloth and hands on stone."""
    long = 2.6
    x = band(noise(long), 300, 1800) * np.clip(sway(long, 2, 8), 0, 1) ** 2 * 0.7
    for at in (0.15, 0.7, 1.5):
        x += mix(long, (at, decay(band(noise(0.3), 60, 500), 0.12, 0.006), 1.3))
    return shape(room(x, 0.7, 0.2, 2200), 0.05, 0.4), 0.45


def loop_b15_breath():
    """Slow and even, close to the ear."""
    x = []
    for i in range(3):
        for seconds, low, high, loud in ((1.9, 500, 2200, 0.8), (0.35, 500, 2200, 0.0), (2.6, 320, 1300, 1.0), (1.0, 500, 1200, 0.0)):
            n = seconds * (1 + 0.04 * i)
            swell = np.sin(np.pi * np.linspace(0, 1, int(n * RATE)) ** 0.7) ** 1.6
            x.append(band(noise(n), low, high)[: len(swell)] * swell * loud)
    x = np.concatenate(x)
    return x + 0.35 * band(np.concatenate([np.zeros(300), x[:-300]]), 150, 500), 0.4


def b15_sink():
    """The beams go down one after another, the foot first, and something opens below."""
    long = 8.5
    t = times(long)
    x = grind(long, 0.8) * 0.5 * np.clip(t / 0.8, 0, 1) * np.clip((6.6 - t) / 1.2, 0, 1)
    for i in range(14):
        x += mix(long, (0.7 + i * 0.40, decay(band(noise(0.5), 40, 300), 0.18, 0.005), 2.0))
    x += band(noise(long), 90, 300) * 0.5 * np.clip(t / 5, 0, 1) * np.clip((8.3 - t) / 2, 0, 1)
    return room(x, 2.6, 0.4, 1800), 0.8


def loop_b15_below():
    """Cool air in a passage, and a drop now and then."""
    long = 20.0
    x = band(noise(long), 60, 210) * 1.6 * (0.6 + 0.4 * sway(long, 0.6, 9)) + band(noise(long), 380, 640) * 0.10 * (0.5 + 0.5 * sway(long, 0.8, 10))
    for at, f in ((3.1, 1180), (9.4, 1420), (14.8, 1050)):
        x += mix(long, (at, decay(sine(slide(f, f * 1.25, 0.12), 0.12), 0.06, 0.001), 0.16))
    return seamless(room(x, 3.4, 0.55, 2600, False), 2.0), 0.4


def b15_push():
    long = 4.0
    t = times(long)
    x = grind(long, 0.8) * np.clip(t / 0.3, 0, 1) * np.clip((3.8 - t) / 0.4, 0, 1)
    return room(x, 1.4, 0.25, 3000), 0.75


def loop_b15_grind():
    """A figure of stone turns in its place."""
    return seamless(room(grind(5.0, 0.5) * 0.8, 1.2, 0.2, 2400, False), 0.8), 0.45


def b15_wipe():
    """A hand over ash, three times."""
    long = 2.9
    x = silence(long)
    for i in range(3):
        n = 0.8
        x += mix(long, (0.1 + i * 0.82, band(noise(n), 700, 4200) * np.sin(np.pi * np.linspace(0, 1, int(n * RATE))) ** 1.4 + grit(n, 60, 1500, 5000, (0.004, 0.015)) * 0.4, 0.7))
    return room(x, 0.8, 0.15, 5000), 0.4


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "b15_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
