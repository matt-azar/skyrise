#!/usr/bin/env python3
"""The sounds of 89, Venus. Writes art/sounds/d89_*.ogg and loop_d89_*.ogg.

  tools/audio/finale_d89.py [notes] [shell] [wheels] [bloom] [spin] [birds]

The strings are tuned to a pure scale of five notes over the D of loop_finale_paradiso, so that
any two of them sound well together."""
import sys

from finale import LONG, circle, hill, swell
from synth import *

SCALE = [1, 9 / 8, 5 / 4, 3 / 2, 5 / 3]
PITCHES = [146.83 * SCALE[i % 5] * 2 ** (i // 5) for i in range(13)]


def string(pitch, seconds=5.2, seed=0):
    """A long gilded string: two that beat slowly, the finger, the wooden body, and an octave that blooms late."""
    own, t = np.random.default_rng(seed), times(seconds)
    x = np.zeros_like(t)
    touch = 0.17 + 0.05 * own.random()
    for apart, loud in ((1.0, 1.0), (1.0011, 0.6), (0.9992, 0.4)):
        for k in range(1, 26):
            f = pitch * apart * k * np.sqrt(1 + 0.00006 * k * k)
            if f > 11000:
                break
            fade = 2.9 / (1 + 0.22 * k + pitch / 900 * k ** 0.6)
            x += np.sin(2 * np.pi * f * t + own.random() * 6.28) * np.sin(np.pi * k * touch) / k ** 1.25 * np.exp(-t / fade) * loud
    x *= np.minimum(t / 0.004, 1)
    bloom = np.sin(2 * np.pi * pitch * 2 * t) * 0.10 + np.sin(2 * np.pi * pitch * 3 * t) * 0.05
    x += bloom * (1 - np.exp(-t / 0.5)) * np.exp(-t / 2.4)
    finger = band(own.uniform(-1, 1, int(0.03 * RATE)), 700, 5200) * np.exp(-times(0.03) * 160)
    x[: len(finger)] += finger * 0.5
    body = band(x, 180, 420) * 0.35 + band(x, 800, 1500) * 0.25
    return x + body


def notes():
    for i, pitch in enumerate(PITCHES):
        x = room(string(pitch, seed=i) * (1.1 - 0.025 * i), 2.8, 0.34, 3600, tail=False)
        save(f"d89_note_{i:02d}", shape(x, 0.001, 1.6), 0.5, 3)


def shell():
    """The same notes as a sea shell keeps them: far off, with the sea round them."""
    for i, pitch in enumerate(PITCHES):
        t = times(4.0)
        x = string(pitch, 4.0, i)
        x = band(x, 250, 1300) * np.minimum(t / 0.5, 1)
        sea = band(np.random.default_rng(i).uniform(-1, 1, len(t)), 300, 900) * np.sin(np.pi * t / 4) ** 2
        save(f"d89_shell_{i:02d}", shape(room(x / x.std() + sea / sea.std() * 0.35, 1.2, 0.5, 1800, tail=False), 0.1, 1.2), 0.4, 2)


def wheels():
    """The rings turning: high notes of the same scale that swell and pass, as from glass."""
    t, x, own = times(LONG), 0, np.random.default_rng(3)
    for i in range(3, 13):
        pitch = PITCHES[i] * 2
        for apart in (-1, 2):
            turns = round(pitch * LONG) + apart
            x = x + np.sin(2 * np.pi * turns * t / LONG + own.random() * 6.28) * swell(LONG, 0.0, i * 7 + apart, 5) ** 3 / (1 + i * 0.12)
    air = circle(LONG, hill(1500, 4500, 1), 5) * swell(LONG, 0.1, 6, 4) * 0.10
    save("loop_d89_wheels", x / x.std() + air, 0.35, 2)


def bloom():
    """The rose opens: stone that sighs, and the whole scale rising under it."""
    long = 9.0
    t = times(long)
    x = np.zeros_like(t)
    for i, pitch in enumerate(PITCHES):
        s = np.maximum(t - i * 0.16, 0)
        x += (np.sin(2 * np.pi * pitch * s) + 0.3 * np.sin(4 * np.pi * pitch * s)) * np.minimum(s / 0.9, 1) ** 2 * np.exp(-np.maximum(s - 1.5, 0) / 2.2) / (1 + i * 0.16)
    own = np.random.default_rng(4)
    stone = band(own.uniform(-1, 1, len(t)), 60, 300) * np.sin(np.pi * np.clip(t / 7, 0, 1)) ** 1.5
    fine = band(own.uniform(-1, 1, len(t)), 900, 3000) * np.sin(np.pi * np.clip(t / 6, 0, 1)) ** 2
    x = x / x.std() + stone / stone.std() * 0.55 + fine / fine.std() * 0.10
    save("d89_bloom", shape(room(x, 3.0, 0.35, 2600, tail=False), 0.05, 2.0), 0.6, 3)


def spin():
    long = 4.0
    t = times(long)
    clicks = np.zeros_like(t)
    tick = decay(ring(3100, [(1, 1, 0.02), (2.3, 0.4, 0.012)], 0.04), 0.03)
    for i in range(52):
        at = int(i / 52 * len(t))
        n = min(len(tick), len(t) - at)
        clicks[at:at + n] += tick[:n] * (0.7 + 0.3 * (i % 4 == 0))
    whirr = circle(long, hill(260, 700, 2), 8) * 0.10
    save("loop_d89_spin", clicks + whirr * (0.7 + 0.3 * np.sin(2 * np.pi * 13 * t / long)), 0.3, 2)
    x = ring(1240, [(1, 1, 0.5), (2.76, 0.5, 0.3), (5.4, 0.25, 0.15)], 1.0)
    save("d89_tick", room(x, 0.8, 0.25, 4000), 0.35, 2)


def birds():
    own = np.random.default_rng(6)
    t = times(5.4)
    beats = np.maximum(np.sin(2 * np.pi * 14.0 / 5.2 * 5.2 * t / 1.0 * 0.2 * 5), 0) ** 3
    x = band(own.uniform(-1, 1, len(t)), 500, 2600) * beats * np.interp(t, [0, 0.2, 2.6, 5.0, 5.4], [0.3, 1, 0.35, 0.8, 0])
    for i in range(26): # Thin copper feathers touch.
        x += np.roll(np.pad(ring(own.uniform(3000, 5200), [(1, 1, 0.06), (1.7, 0.5, 0.04)], 0.1), (0, len(t) - int(0.1 * RATE))), int(own.uniform(0, 4.8) * RATE)) * 0.05
    save("d89_wings", shape(room(x, 1.2, 0.25, 3500, tail=False), 0.01, 0.4), 0.35, 2)
    s = times(1.6)
    f = np.interp(s, [0, 0.15, 0.35, 0.5, 0.75, 1.3, 1.6], [430, 500, 455, 470, 540, 440, 420])
    loud = np.interp(s, [0, 0.06, 0.3, 0.38, 0.5, 0.62, 1.25, 1.5, 1.6], [0, 0.6, 0.5, 0.05, 0.05, 1, 0.7, 0, 0])
    coo = (np.sin(2 * np.pi * np.cumsum(f) / RATE) + 0.2 * np.sin(4 * np.pi * np.cumsum(f) / RATE)) * loud * (1 + 0.25 * np.sin(2 * np.pi * 24 * s))
    save("d89_coo", room(coo, 1.0, 0.3, 2500), 0.3, 2)


if __name__ == "__main__":
    for make in (notes, shell, wheels, bloom, spin, birds):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
            print(make.__name__)
