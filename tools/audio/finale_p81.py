#!/usr/bin/env python3
"""The sounds of 81. Writes art/sounds/finale_p81_*.ogg and loop_finale_p81_*.ogg.

  tools/audio/finale_p81.py [NAME...]    step give fall hand voice dawn thread
"""
import sys

from finale import circle, hill, swell
from synth import *

own = np.random.default_rng(81)


def noise_(seconds):
    return own.uniform(-1, 1, len(times(seconds)))


def step():
    """A bare step on stone, close to the ear, with its answer from the cliff."""
    heel = decay(band(noise_(0.4), 90, 700), 0.035, 0.002) + decay(band(noise_(0.4), 1500, 5200), 0.012, 0.001) * 0.35
    sole = decay(band(noise_(0.4), 250, 2400), 0.05, 0.02) * 0.4
    x = mix(1.6, (0.0, heel, 1.0), (0.075, sole, 0.7), (0.31, band(heel, 200, 1500), 0.14), (0.52, band(heel, 200, 900), 0.07))
    save("finale_p81_step", shape(room(x, 1.4, 0.22, 2400, tail=False), 0.001, 0.4), 0.6, 3)


def give():
    """Stone grinds and cracks under a weight."""
    t = times(1.3)
    grit = np.zeros_like(t)
    for _ in range(190):
        grit[int(own.uniform(0, 1.2) ** 0.8 * RATE)] += own.uniform(0.1, 1)
    grit = band(np.convolve(grit, np.exp(-times(0.02) * 260))[: len(t)] * noise_(1.3), 300, 3600)
    cracks = [(at, decay(band(noise_(0.3), 500, 6000), 0.018, 0.001), loud) for at, loud in ((0.02, 0.8), (0.33, 0.5), (0.62, 0.9), (0.9, 1.0))]
    low = band(noise_(1.3), 40, 130) * np.linspace(0.2, 1, len(t))
    x = mix(1.6, (0, grit, 1.6), (0, low, 1.2), *cracks)
    save("finale_p81_give", shape(room(x, 0.9, 0.18, 2600, tail=False), 0.004, 0.3), 0.7, 3)


def fall():
    """It goes. Pieces knock on the way down, farther and farther."""
    parts = [(0.0, decay(band(noise_(0.9), 60, 900), 0.22, 0.01), 1.0)]
    at, loud = 0.35, 0.7
    for i in range(15):
        parts.append((at, decay(band(noise_(0.5), 140 + 20 * i, 1600 - 70 * i), 0.05 + 0.006 * i, 0.002), loud * own.uniform(0.5, 1)))
        at += own.uniform(0.08, 0.32)
        loud *= 0.84
    save("finale_p81_fall", shape(room(mix(4.2, *parts), 2.6, 0.4, 1700, tail=False), 0.004, 1.0), 0.7, 3)


def hand():
    """A warm wind that comes up from below and holds."""
    t = times(3.4)
    rise = np.sin(np.pi * np.clip(t / 3.3, 0, 1) ** 0.7) ** 1.5
    air = band(noise_(3.4), 160, 900) * rise * 0.9
    tones = sum(np.sin(2 * np.pi * f * t + own.random() * 6) * a for f, a in ((146.8, 0.3), (220.0, 0.26), (293.7, 0.2), (440.0, 0.1), (587.3, 0.05)))
    save("finale_p81_hand", shape(room(air + tones * rise ** 1.6 * 0.8, 2.4, 0.35, 2600, tail=False), 0.05, 0.8), 0.55, 3)


def voice():
    """Something flies past: air torn open, and three open vowels in it, far too fast to be words."""
    t = times(3.6)
    near = np.exp(-((t - 1.75) / 0.42) ** 2)
    pitch = 210 * 2 ** (-0.35 * np.tanh((t - 1.75) * 3))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    source = sum(np.sin(phase * k) / k for k in range(1, 22)) + noise_(3.6) * 0.5
    sung = band(source, 500, 1000) * (0.6 + 0.4 * np.sin(2 * np.pi * 2.6 * t)) + band(source, 2300, 3100) * 0.25
    x = band(noise_(3.6), 300, 2600) * near * 0.7 + sung * near ** 0.7 * 0.6
    save("finale_p81_voice", shape(room(x, 3.0, 0.5, 2800, tail=False), 0.2, 0.9), 0.5, 3)


def dawn():
    """The sun comes in: an open chord that widens from the lowest voice up."""
    t = times(9.0)
    x = np.zeros_like(t)
    for i, f in enumerate((73.4, 110.0, 146.8, 220.0, 293.7, 370.0, 440.0, 587.3, 740.0)):
        swells = np.clip((t - 0.45 * i) / 2.2, 0, 1) ** 1.6 * np.clip((9.0 - t) / 4.0, 0, 1)
        for off in (-0.9, 0.0, 1.1):
            x += np.sin(2 * np.pi * (f + off * 0.35) * t + own.random() * 6) * swells / (1 + i * 0.55)
    x += band(noise_(9.0), 1200, 5200) * np.clip(t / 3, 0, 1) * np.clip((7.5 - t) / 4, 0, 1) * 0.25
    save("finale_p81_dawn", shape(room(x, 3.2, 0.4, 4200, tail=False), 0.05, 1.5), 0.6, 3)


def thread():
    """What the line of light sounds like, if it does: two strings that hardly part."""
    long = 16.0
    t = times(long)
    x = np.zeros_like(t)
    for f, loud in ((293.6875, 1.0), (294.0, 0.8), (440.0, 0.45), (440.4375, 0.35), (587.375, 0.2), (880.0, 0.08)):
        x += np.sin(2 * np.pi * f * t + own.random() * 6) * loud * swell(long, 0.35, int(f), 4)
    x += circle(long, hill(700, 1500), 5) * 0.09 * swell(long, 0.3, 9)
    save("loop_finale_p81_thread", x, 0.4, 3)


if __name__ == "__main__":
    for made in (step, give, fall, hand, voice, dawn, thread):
        if len(sys.argv) < 2 or made.__name__ in sys.argv[1:]:
            made()
