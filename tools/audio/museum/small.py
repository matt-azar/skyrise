#!/usr/bin/env python3
"""Sounds of the Hall of Small Things."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def pulses(pitch, seconds, starts, long, wobble=0.0):
    x = silence(seconds)
    t = times(long)
    for at in starts:
        tone = np.sin(2 * np.pi * pitch * (1 + wobble * t) * t) * np.sin(np.pi * t / long) ** 0.8
        i = int(at * RATE)
        n = min(len(tone), len(x) - i)
        x[i:i + n] += tone[:n] * (0.85 + 0.3 * dice.random())
    return x


def loop_museum_small_field():  # Field cricket: three or four pulses to a chirp.
    s = 3.2
    return pulses(4700, s, [c * 0.64 + p * 0.042 for c in range(5) for p in range(4)], 0.026) * 0.9


def loop_museum_small_tree():  # Snowy tree cricket: even, bell-like chirps, 2.5 a second at 20 C.
    s = 3.2
    return pulses(2900, s, [c * 0.4 + p * 0.016 for c in range(8) for p in range(8)], 0.013)


def loop_museum_small_katydid():
    s = 4.8
    x = silence(s)
    for c in range(3):
        for k in range(3 if c != 1 else 2):
            burst = decay(band(noise(0.16), 2600, 6800), 0.09, 0.02) * (0.6 + 0.4 * np.sign(sine(95, 0.16)))
            i = int((c * 1.6 + k * 0.23) * RATE)
            x[i:i + len(burst)] += burst
    return x


def loop_museum_small_conehead():  # A buzz like a sewing machine.
    s = 3.0
    return band(noise(s), 7000, 11000) * (0.5 + 0.5 * np.sign(sine(10, s))) * 0.8


def loop_museum_small_cicada():
    s = 8.0
    swell = np.sin(np.pi * times(s) / s) ** 1.6
    return band(noise(s), 5200, 8200) * (0.6 + 0.4 * sine(110, s)) * swell


def loop_museum_small_peeper():
    s = 4.0
    x = silence(s)
    for i, at in enumerate([0.0, 1.05, 2.0, 3.1]):
        for d, p, v in ((0.0, 2950, 1.0), (0.37, 3080, 0.45)):
            y = sine(slide(p, p * 1.06, 0.13), 0.13) * np.sin(np.pi * times(0.13) / 0.13) * v
            k = int((at + d) * RATE)
            x[k:k + len(y)] += y
    return x


def museum_small_drawer():
    x = band(noise(0.55), 180, 1500) * np.linspace(1, 0.4, len(noise(0.55))) * 0.6
    return mix(0.75, (0.0, shape(x, 0.05, 0.12), 0.8), (0.5, decay(band(noise(0.12), 90, 700), 0.05), 1.0))


def museum_small_objective():
    return mix(0.35, *[(i * 0.05, decay(band(noise(0.03), 1800, 7000), 0.008), 0.35) for i in range(4)], (0.22, ring(1500, METAL if "METAL" in globals() else BELL, 0.12), 0.5))


def museum_small_rustle():
    return mix(0.7, *[(0.02 + 0.5 * dice.random(), decay(band(noise(0.05), 2500, 9000), 0.02), 0.3 + 0.5 * dice.random()) for _ in range(12)])


def museum_small_tap():
    return mix(0.4, (0.0, ring(900, GLASS, 0.12), 0.7), (0.13, ring(940, GLASS, 0.14), 0.8))


def loop_museum_small_whir():
    s = 1.0
    return band(noise(s), 120, 900) * (0.55 + 0.45 * sine(12, s)) + 0.12 * sine(60, s)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("museum_small", "loop_museum_small")):
            x = make()
            save(name, x)
            print(name, round(len(x) / RATE, 2))
