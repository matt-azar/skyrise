#!/usr/bin/env python3
"""Sounds of the toy store and the candy shop on level 15 of the mall."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def tines(f, seconds, fade):
    t = times(seconds)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 5) + 0.25 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 9)
    return shape(x * np.exp(-t / fade), 0.004, 0.1)


def mall_toys_key():  # C4. Played faster for higher notes.
    x = tines(261.63, 1.6, 0.45)
    x[: int(0.05 * RATE)] += band(noise(0.05), 100, 900) * np.linspace(0.4, 0, int(0.05 * RATE))
    return room(x, 0.5, 0.15)


def mall_toys_chime():  # C5.
    return ring(523.25, [(1, 1, 1.4), (2.76, 0.5, 0.7), (5.4, 0.22, 0.3), (8.9, 0.1, 0.12)], 2.0)


def loop_mall_toys_train():  # Four clacks to a turn, over a small motor.
    s = 1.6
    x = band(noise(s), 90, 500) * 0.12 + sine(100, s) * 0.06 + sine(200, s) * 0.03
    for i in range(4):
        for d, v in ((0.0, 1.0), (0.09, 0.7)):
            y = decay(band(noise(0.06), 500, 3800), 0.03) * v * 0.6
            k = int((i * 0.4 + 0.02 + d) * RATE)
            x[k:k + len(y)] += y
    return x


def mall_toys_whistle():
    s = 0.95
    t = times(s)
    bend = 1 - 0.05 * np.exp(-t * 14) - 0.03 * np.maximum(t - 0.75, 0) / 0.2
    x = sum(sine(f * bend, s) * v for f, v in ((880, 1), (1108, 0.8), (1318, 0.6))) + band(noise(s), 900, 3000) * 0.5
    return room(shape(x, 0.05, 0.16), 0.6, 0.2)


def mall_toys_crash():
    return mix(1.0, *[(0.03 + 0.5 * dice.random() ** 1.6, ring(500 + 900 * dice.random(), WOOD if i % 2 else METAL, 0.2), 0.3 + 0.6 * dice.random()) for i in range(14)])


def loop_mall_toys_claw():  # A gantry motor.
    s = 1.0
    return sine(92, s) * 0.5 + np.sign(sine(184, s)) * 0.12 + band(noise(s), 800, 2600) * 0.14 * (0.6 + 0.4 * sine(23, s))


def mall_toys_grab():
    return mix(0.6, (0.0, ring(320, METAL, 0.15), 0.7), (0.16, ring(250, METAL, 0.2), 0.9), (0.18, decay(band(noise(0.1), 300, 2400), 0.05), 0.5))


def mall_toys_prize():
    return room(mix(1.5, *[(i * 0.11, tines(hertz(n), 0.6, 0.2), 0.8) for i, n in enumerate((67, 72, 76, 79, 84))]), 0.6, 0.2)


def mall_toys_wind():  # A key turning in a clockwork.
    return mix(0.55, *[(i * 0.045, decay(band(noise(0.03), 1500, 7500), 0.012), 0.4 + 0.05 * i) for i in range(10)])


def loop_mall_toys_clockwork():
    s = 1.0
    x = band(noise(s), 1000, 6000) * 0.04
    for i in range(18):
        y = decay(band(noise(0.025), 1800, 8000), 0.01) * (0.5 + 0.3 * (i % 2))
        k = int(i / 18 * RATE)
        x[k:k + len(y)] += y[: len(x) - k]
    return x


def mall_toys_spring():
    s = 1.0
    t = times(s)
    return shape(sine(260 + 190 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 3) + 160 * t, s) * np.exp(-t * 3.4), 0.002, 0.1) + 0.2 * decay(noise(s), 0.05)


def mall_toys_squeak():
    s = 0.42
    p = np.concatenate([slide(700, 1500, 0.12), slide(1500, 1350, 0.1), slide(1100, 620, 0.2)])
    x = sine(np.resize(p, int(s * RATE)), s)
    return shape(x + 0.3 * np.sign(x) + 0.25 * band(noise(s), 1500, 6000), 0.02, 0.08)


def mall_toys_boom():  # Someone very large, tapping on the roof.
    x = decay(sine(slide(62, 31, 1.4, 0.4), 1.4), 1.0, 0.012) + 0.3 * decay(band(noise(1.4), 40, 220), 0.7, 0.02)
    return room(x, 1.8, 0.5, 700)


def mall_toys_tap():
    return ring(240, WOOD, 0.25)


def mall_toys_glass():  # Beads tumbling in a tube.
    return mix(0.7, *[(0.5 * dice.random(), ring(2600 + 2600 * dice.random(), GLASS, 0.1), 0.2 + 0.5 * dice.random()) for _ in range(16)])


def mall_toys_marble():
    return mix(0.4, (0, ring(1900, GLASS, 0.1), 0.6), (0.09, ring(2100, GLASS, 0.08), 0.3), (0.14, ring(2000, GLASS, 0.06), 0.15))


def loop_mall_toys_rolling():
    s = 1.4
    return band(noise(s), 260, 1500) * (0.7 + 0.3 * sine(10 / 1.4, s)) * 0.6


def mall_toys_bell():
    return mix(1.4, (0, ring(2093, BELL, 1.3), 1.0))


def mall_toys_drum():
    return decay(sine(slide(210, 120, 0.4, 0.4), 0.4), 0.3) + 0.25 * decay(band(noise(0.4), 700, 4000), 0.12)


def mall_candy_scoop():  # Hard candy into paper.
    return mix(0.9, *[(0.05 + 0.55 * dice.random(), decay(band(noise(0.04), 1300, 6500), 0.015), 0.3 + 0.6 * dice.random()) for _ in range(26)], (0.0, decay(band(noise(0.3), 2500, 9000), 0.2, 0.03), 0.2))


def mall_candy_bag():
    return mix(0.6, *[(0.45 * dice.random(), decay(band(noise(0.05), 2600, 10000), 0.02), 0.3 + 0.6 * dice.random()) for _ in range(18)])


def mall_candy_lid():
    return mix(0.45, (0, ring(780, WOOD, 0.1), 0.6), (0.12, ring(1300, GLASS, 0.1), 0.25))


def mall_candy_crackle():
    return mix(1.6, *[(1.45 * dice.random() ** 1.3, decay(band(noise(0.02), 2500, 12000), 0.006), 0.2 + 0.8 * dice.random()) for _ in range(70)])


def loop_mall_candy_pull():  # The taffy machine: gears, and a soft slap twice a turn.
    s = 2.0
    x = sine(56, s) * 0.3 + sine(112, s) * 0.15 + band(noise(s), 200, 900) * 0.08
    for i in range(16):
        y = decay(band(noise(0.04), 700, 2600), 0.02) * 0.14
        k = int(i / 8 * RATE)
        x[k:k + len(y)] += y[: len(x) - k]
    for at in (0.45, 1.45):
        y = decay(band(noise(0.2), 120, 900), 0.1, 0.02) * 0.7
        k = int(at * RATE)
        x[k:k + len(y)] += y
    return x


def loop_mall_candy_chocolate():
    s = 3.0
    x = band(noise(s), 180, 900) * 0.35 * (0.8 + 0.2 * sine(1, s))
    for _ in range(26):
        f = 260 + 300 * dice.random()
        y = decay(sine(slide(f, f * 1.5, 0.09), 0.09), 0.06, 0.01) * 0.25
        k = int(dice.random() * (s - 0.12) * RATE)
        x[k:k + len(y)] += y
    return x


def mall_candy_key():
    return shape(sine(1046, 0.09) + 0.4 * sine(1568, 0.09), 0.004, 0.03)


def mall_candy_win():
    notes = ((60, 0), (64, 0.13), (67, 0.26), (72, 0.39), (67, 0.52), (72, 0.65), (76, 0.65), (79, 0.65))
    return room(mix(2.0, *[(a, tines(hertz(n), 0.9, 0.35), 0.6) for n, a in notes], (0.65, ring(2093, BELL, 1.0), 0.2)), 0.8, 0.25)


def mall_candy_chew():
    return mix(1.2, *[(i * 0.36, decay(band(noise(0.22), 150, 1100), 0.13, 0.04), 0.8) for i in range(3)], *[(i * 0.36 + 0.16, decay(band(noise(0.06), 900, 3500), 0.03, 0.01), 0.3) for i in range(3)])


def mall_candy_register():
    return mix(1.4, (0, ring(300, METAL, 0.2), 0.5), (0.08, ring(1760, BELL, 1.1), 0.8), (0.12, decay(band(noise(0.4), 300, 2600), 0.25, 0.05), 0.5), (0.42, ring(180, WOOD, 0.2), 0.9))


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("mall_", "loop_mall_")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            x = make()
            save(name, x)
            print(name, round(len(x) / RATE, 2))
