#!/usr/bin/env python3
"""The sounds of level 83, the track. Writes art/sounds/finale_p83_*.ogg and loop_finale_p83_*.ogg.

  tools/audio/finale_p83.py [NAME...]    feet breath ribbon wind water shell drink stone leaves
"""
import sys

from finale import circle, hill, swell
from synth import *


def foot(own, heavy=1.0):
    """One bare foot on marble: the sole's slap over a dull weight."""
    n = int(0.22 * RATE)
    slap = band(own.uniform(-1, 1, n), 260, own.uniform(900, 1500)) * np.exp(-times(0.22) * own.uniform(55, 80))
    weight = np.sin(2 * np.pi * np.cumsum(np.interp(times(0.22), [0, 0.05, 0.22], [105, 62, 48])) / RATE) * np.exp(-times(0.22) * 24)
    return slap * 0.5 + weight * heavy


def feet():
    """Many of them coming down almost together."""
    for i in range(4):
        own = np.random.default_rng(40 + i)
        parts = [(max(0.0, 0.05 + own.normal(0, 0.022)), foot(own, own.uniform(0.7, 1.2)), own.uniform(0.25, 0.8)) for _ in range(11)]
        x = mix(0.62, *parts)
        save(f"finale_p83_feet_{i}", shape(room(x, 0.9, 0.16, 1900, tail=False), 0.002, 0.15), 0.6, 3)


def breath():
    """In through the mouth and out, at a run. Not close to the ear."""
    own = np.random.default_rng(9)
    for name, long, low, high in (("in", 0.52, 700, 2600), ("out", 0.62, 380, 1700)):
        for i in range(2):
            t = times(long)
            wave = np.sin(np.pi * np.clip(t / long, 0, 1) ** (0.8 if name == "in" else 0.55)) ** 1.6
            x = band(own.uniform(-1, 1, len(t)), low * own.uniform(0.92, 1.08), high) * wave
            x += band(own.uniform(-1, 1, len(t)), low * 0.5, low) * wave * 0.4
            save(f"finale_p83_breath_{name}_{i}", shape(x, 0.03, 0.08), 0.28, 3)


def ribbon():
    """The light parts: a soft tear, and a fifth that opens upward."""
    t = times(4.2)
    own = np.random.default_rng(15)
    tear = band(own.uniform(-1, 1, len(t)), 1500, 6000) * np.exp(-t * 9) * np.minimum(t / 0.01, 1) * 0.5
    x = tear + 0
    for pitch, loud, begin, long in ((196.0, 0.8, 0.0, 1.6), (294.0, 0.7, 0.10, 1.7), (392.0, 0.5, 0.25, 1.8), (588.0, 0.28, 0.45, 1.6), (784.0, 0.16, 0.7, 1.4), (1176.0, 0.07, 0.95, 1.2)):
        s = np.maximum(t - begin, 0)
        x += np.sin(2 * np.pi * pitch * s + 0.6 * np.sin(2 * np.pi * pitch * 2.01 * s) * np.exp(-s * 3)) * loud * np.minimum(s / 0.03, 1) * np.exp(-s / long * 1.6) * 0.5
    save("finale_p83_ribbon", shape(room(x, 2.6, 0.32, 3600, tail=False), 0.004, 1.2), 0.5, 3)


def wind():
    """Air past the ears of somebody who runs."""
    long = 16.0
    x = circle(long, hill(110, 420, 2), 51) * swell(long, 0.5, 52, 7) + circle(long, hill(600, 1700, 2), 53) * swell(long, 0.1, 54, 9) * 0.22
    save("loop_finale_p83_wind", x, 0.5, 1)


def water():
    long = 12.0
    x = circle(long, hill(160, 900, 1), 61) * swell(long, 0.85, 62, 9) + circle(long, hill(1800, 5200, 1), 63) * swell(long, 0.7, 64, 11) * 0.35
    save("loop_finale_p83_water", x, 0.5, 1)


def shell():
    """What is heard in the siren's shell: the sea, and two voices that never quite sing."""
    long = 24.0
    t = times(long)
    x = circle(long, hill(220, 620, 3), 71) * swell(long, 0.3, 72, 4) * 0.20
    notes = [(0.0, 293.66), (3.4, 349.23), (6.0, 329.63), (9.2, 293.66), (12.0, 440.0), (15.2, 392.0), (18.0, 349.23), (21.0, 329.63), (24.0, 293.66)]
    for apart, loud, late in ((1.0, 0.6, 0.0), (1.498, 0.26, 1.1)):
        at = (t - late) % long
        pitch = np.interp(at, [n[0] for n in notes], [n[1] for n in notes])
        steps = np.zeros_like(t)
        for (a, one), (b, two) in zip(notes, notes[1:]): # Each note slides late into the next.
            k = np.clip((at - (b - 0.7)) / 0.7, 0, 1)
            steps += np.where((at >= a) & (at < b), one + (two - one) * k * k * (3 - 2 * k), 0)
        steps = np.where(steps == 0, pitch, steps) * apart * (1 + 0.006 * np.sin(2 * np.pi * 5 * t))
        turns = np.cumsum(steps) / RATE
        turns *= round(turns[-1]) / turns[-1] # Whole turns, so that it closes.
        voice = sum(np.sin(2 * np.pi * turns * k) * w for k, w in ((1, 1.0), (2, 0.42), (3, 0.16), (4, 0.10), (5, 0.03)))
        hush = 0.5 + 0.5 * np.cos(2 * np.pi * (at / 6.0)) # A breath between phrases.
        x = x + voice * loud * (1 - hush ** 6) * swell(long, 0.6, 73, 5)
    wet = fftconvolve(np.concatenate([x, x]), decay(np.random.default_rng(74).uniform(-1, 1, int(1.4 * RATE)), 1.4))[int(long * RATE): 2 * int(long * RATE)]
    x = x + band(wet, 200, 1800) / np.abs(wet).max() * 0.5
    save("loop_finale_p83_shell", x, 0.4, 1)


def drink():
    own = np.random.default_rng(81)
    x = band(own.uniform(-1, 1, int(1.6 * RATE)), 700, 3200) * np.interp(times(1.6), [0, 0.1, 1.2, 1.6], [0, 0.4, 0.3, 0])
    drops = [(own.uniform(0.05, 1.5), decay(sine(slide(p, p * 1.7, 0.09, 0.6), 0.09), 0.08), own.uniform(0.2, 0.7)) for p in own.uniform(420, 1300, 26)]
    save("finale_p83_drink", shape(room(x * 0.4 + mix(1.6, *drops), 0.6, 0.15, 3000, tail=False), 0.01, 0.3), 0.4, 3)


def stone():
    """Toes set into the grooves of the starting stone."""
    own = np.random.default_rng(91)
    grit = band(own.uniform(-1, 1, int(0.5 * RATE)), 500, 2400) * np.interp(times(0.5), [0, 0.05, 0.2, 0.26, 0.4, 0.5], [0, 0.5, 0.1, 0.6, 0.1, 0]) * 0.5
    save("finale_p83_stone", shape(room(mix(0.9, (0, grit, 1), (0.03, foot(own), 0.7), (0.27, foot(own), 0.8)), 0.7, 0.15, 2200, tail=False), 0.004, 0.2), 0.45, 3)


def leaves():
    own = np.random.default_rng(95)
    x = np.zeros(int(0.8 * RATE))
    for _ in range(70):
        i, long = int(own.beta(2, 3) * 0.7 * RATE), own.uniform(0.004, 0.02)
        s = band(own.uniform(-1, 1, int(long * RATE) + 40), 1800, 7000) * own.uniform(0.1, 1)
        x[i:i + len(s)] += s[: len(x) - i]
    save("finale_p83_leaves", shape(x, 0.01, 0.2), 0.3, 3)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["feet", "breath", "ribbon", "wind", "water", "shell", "drink", "stone", "leaves"]:
        globals()[name]()
