#!/usr/bin/env python3
"""Makes the sounds of the craft in the secret lab: its hum, its answers and its flight.

  tools/audio/lab_saucer.py [NAME...]
"""
import sys

import numpy as np

from synth import *

SOFT = [(1, 1, 1.6), (2.0, 0.28, 1.0), (3.01, 0.14, 0.7), (4.24, 0.07, 0.4), (0.5, 0.25, 1.8)]


def whole(f, seconds):
    """The nearest pitch that fits a loop a whole number of times."""
    return round(f * seconds) / seconds


def tone(f, seconds, beats=0.0, depth=0.0, phase=0.0):
    t = times(seconds)
    return np.sin(2 * np.pi * whole(f, seconds) * t + phase) * (1 - depth + depth * np.sin(2 * np.pi * whole(beats, seconds) * t + phase))


def air(seconds, low, high, fade=1.5):
    return seamless(band(noise(seconds + fade), low, high), fade)


def loop_lab_saucer_hum():
    s = 16.0
    x = tone(55, s, 0.25, 0.2) + 0.7 * tone(82.6, s, 0.1875, 0.3, 1) + 0.35 * tone(110.4, s, 0.375, 0.5, 2) + 0.22 * tone(207, s, 0.125, 0.5, 3) + 0.10 * tone(311, s, 0.3125, 0.6, 1.4)
    save("loop_lab_saucer_hum", x + air(s, 120, 420) * 0.12, 0.5)


def loop_lab_saucer_drive():
    s = 12.0
    x = silence(s)
    for f, a, b in ((110, 1, 0.25), (110.6, 0.8, 0.17), (165, 0.6, 0.33), (220.7, 0.45, 0.25), (277, 0.28, 0.5), (330.5, 0.25, 0.42), (495, 0.12, 0.67), (661, 0.06, 0.83)):
        x += a * tone(f, s, b, 0.35, f)
    t = times(s)
    x *= 0.86 + 0.14 * np.sin(2 * np.pi * 6 * t)  # A slow flutter, like something large turning
    save("loop_lab_saucer_drive", x + air(s, 300, 900) * 0.18, 0.5)


def loop_lab_saucer_wind():
    s = 14.0
    t = times(s)
    x = air(s, 180, 900) * (0.7 + 0.3 * np.sin(2 * np.pi * t * 3 / s)) + air(s, 900, 3600) * 0.3 * (0.5 + 0.5 * np.sin(2 * np.pi * t * 4 / s + 1))
    save("loop_lab_saucer_wind", x, 0.5, 1)


def loop_lab_saucer_beam():
    s = 8.0
    t = times(s)
    x = 0.8 * tone(247, s, 0.5, 0.2) + 0.5 * tone(371, s, 0.75, 0.4, 1) + 0.3 * tone(494.4, s, 1.0, 0.5, 2) + 0.12 * tone(988, s, 2.5, 0.8)
    x *= 0.8 + 0.2 * np.sin(2 * np.pi * 9 * t)
    save("loop_lab_saucer_beam", x + air(s, 1500, 5000) * 0.10, 0.42)


def loop_lab_saucer_thread():
    """A signal waiting for an answer: one glassy note that comes and goes."""
    s = 9.0
    t = times(s)
    x = tone(392, s) + 0.35 * tone(784.5, s, 0.33, 0.6) + 0.12 * tone(1176, s, 0.55, 0.8) + 0.25 * tone(196, s)
    x *= 0.25 + 0.75 * (0.5 + 0.5 * np.sin(2 * np.pi * t * 3 / s)) ** 2
    save("loop_lab_saucer_thread", x + air(s, 2500, 6000) * 0.03, 0.45)


def lab_saucer_touch():
    save("lab_saucer_touch", room(shape(ring(330, SOFT, 2.2, 0.001) * np.minimum(times(2.2) / 0.03, 1), 0.02, 0.4), 2.0, 0.5, 5000), 0.55)


def lab_saucer_answer():
    x = mix(4.5, (0, ring(392, SOFT, 4.0, 0.001), 1), (0.09, ring(588, SOFT, 3.6, 0.001), 0.7), (0.2, ring(784, SOFT, 3.2, 0.001), 0.45), (0.34, ring(1176, SOFT, 2.4), 0.2))
    save("lab_saucer_answer", room(shape(x, 0.03, 0.8), 2.6, 0.6, 6000), 0.6)


def lab_saucer_chord():
    """All eight at once, for the only time."""
    x = silence(11.0)
    for i, r in enumerate((0.75, 1, 1.125, 1.25, 1.40625, 1.5, 1.6875, 2)):
        note = np.concatenate([silence(i * 0.42), shape(sine(392 * r, 9 - i * 0.42) + 0.3 * sine(784 * r, 9 - i * 0.42) + 0.4 * sine(196 * r, 9 - i * 0.42), 0.25, 4.0)])
        x[:len(note)] += note * (0.8 + 0.2 * np.sin(2 * np.pi * (0.9 + i * 0.13) * times(len(note) / RATE)[:len(note)]))
    save("lab_saucer_chord", room(x, 3.5, 0.6, 5000), 0.7)


def lab_saucer_melt():
    s = 2.6
    x = band(noise(s), 300, 1800) * np.hanning(int(s * RATE)) ** 2 * 0.35
    for f in (165, 247.5, 371):
        x += sine(slide(f, f * 1.5, s, 1.6), s) * np.hanning(int(s * RATE)) * 0.4
    save("lab_saucer_melt", room(x, 1.6, 0.4), 0.5)


def lab_saucer_lift():
    s = 3.4
    k = np.linspace(0, 1, int(s * RATE))
    x = sum(sine(slide(f, f * 2, s, 1.8), s) * a for f, a in ((55, 1), (82.7, 0.6), (165.6, 0.35), (331, 0.12)))
    x = x * np.sin(np.pi * k ** 0.6) + band(noise(s), 90, 500) * np.sin(np.pi * k) * 0.35
    save("lab_saucer_lift", room(x, 1.4, 0.3), 0.65)


def lab_saucer_land():
    s = 3.0
    k = np.linspace(0, 1, int(s * RATE))
    x = sum(sine(slide(f * 2, f, s, 0.6), s) * a for f, a in ((55, 1), (82.7, 0.6), (165.6, 0.3))) * (1 - k) ** 1.2
    x += np.concatenate([silence(0.8), decay(sine(slide(80, 38, 1.0, 0.5), 1.0), 0.5, 0.01), silence(1.2)])[:len(x)] * 0.8
    save("lab_saucer_land", room(shape(x, 0.05, 0.3), 1.6, 0.35), 0.65)


def lab_saucer_burst():
    s = 2.4
    k = np.linspace(0, 1, int(s * RATE))
    x = sum(sine(slide(f, f * 3, s, 0.7), s) * a for f, a in ((82.5, 1), (124, 0.6), (247, 0.35), (495, 0.12))) * np.sin(np.pi * k ** 0.5) ** 1.4
    x += band(noise(s), 400, 3500) * np.sin(np.pi * k ** 0.45) ** 3 * 0.45
    save("lab_saucer_burst", x, 0.6)


def lab_saucer_bump():
    x = ring(98, [(1, 1, 1.4), (1.5, 0.6, 1.1), (2.76, 0.4, 0.8), (4.1, 0.2, 0.5), (5.9, 0.1, 0.3)], 2.4, 0.01) + decay(np.concatenate([band(noise(0.3), 80, 700), silence(2.1)]), 0.12) * 0.6
    save("lab_saucer_bump", room(x, 1.8, 0.4, 3000), 0.6)


def lab_saucer_beam():
    s = 1.1
    x = sum(sine(slide(f * 0.5, f, s, 0.35), s) * a for f, a in ((247, 1), (371, 0.6), (494, 0.3))) * shape(np.ones(int(s * RATE)), 0.03, 0.6)
    save("lab_saucer_beam", room(x, 1.0, 0.3), 0.5)


def lab_saucer_press():
    """Two acres of grass lying down."""
    s = 4.2
    k = np.linspace(0, 1, int(s * RATE))
    t = times(s)
    x = band(noise(s), 1400, 7000) * np.sin(np.pi * k ** 0.7) * (0.6 + 0.4 * np.sin(2 * np.pi * (3 + 3 * k) * t)) * 0.5
    x += sum(sine(f, s) * a for f, a in ((196, 0.4), (294, 0.3), (441, 0.15))) * np.sin(np.pi * k) ** 2
    save("lab_saucer_press", room(x, 1.2, 0.3, 6000), 0.5)


def lab_saucer_petal():
    s = 1.0
    x = sine(slide(420, 640, s, 0.6), s) * np.hanning(int(s * RATE)) * 0.5 + band(noise(s), 900, 3000) * np.hanning(int(s * RATE)) ** 2 * 0.25
    save("lab_saucer_petal", room(x, 1.0, 0.4), 0.4)


def lab_saucer_seat():
    s = 1.5
    x = band(noise(s), 150, 900) * np.hanning(int(s * RATE)) ** 1.5 * 0.6 + sine(slide(196, 147, s), s) * np.hanning(int(s * RATE)) * 0.5
    save("lab_saucer_seat", room(x, 0.8, 0.25), 0.45)


def lab_saucer_breath():
    """The room fills its lungs."""
    s = 3.2
    k = np.linspace(0, 1, int(s * RATE))
    x = band(noise(s), 200, 1100) * np.sin(np.pi * k ** 0.8) ** 2 * 0.6 + sum(sine(f, s) * a for f, a in ((110, 0.5), (165, 0.35), (277, 0.2))) * np.sin(np.pi * k) ** 2
    save("lab_saucer_breath", room(x, 1.8, 0.4), 0.5)


def lab_saucer_beat():
    x = silence(4.6)
    for i in range(5):
        for off, loud in ((0, 1), (0.24, 0.65)):
            q = decay(sine(slide(74, 44, 0.4, 0.5), 0.4), 0.22, 0.012) * loud
            j = int((i * 0.88 + off) * RATE)
            x[j:j + len(q)] += q
    save("lab_saucer_beat", band(x, 25, 300), 0.7)


if __name__ == "__main__":
    makers = {k: v for k, v in globals().items() if k.startswith(("lab_saucer_", "loop_lab_saucer_"))}
    for name in sys.argv[1:] or makers:
        makers[name]()
        print(name)
