#!/usr/bin/env python3
"""Makes the sounds of the new B10: a large quiet room, and the glass of its chandelier.

  tools/audio/inferno_b10.py
"""
from synth import *


def loop_inferno_b10_room():
    """Air in a large hall, with the hum of lamps a long way under it."""
    long = 14.0
    t = times(long)
    x = band(noise(long), 45, 160) * 1.6 * (0.8 + 0.2 * np.sin(2 * np.pi * t / 7)) + band(noise(long), 160, 700) * 0.28 * (0.7 + 0.3 * np.sin(2 * np.pi * 2 * t / long + 1))
    x += 0.012 * sine(60, long) + 0.008 * sine(120, long)
    return seamless(room(x, 2.5, 0.4, 1800, False), 2.0), 0.4


def _glass(seed):
    r = np.random.default_rng(seed)
    parts = [(r.uniform(0, 1.3), ring(r.uniform(1900, 3600), GLASS, 1.2, 0.01), r.uniform(0.2, 0.7)) for _ in range(5)]
    return room(mix(3.0, *parts), 2.6, 0.7, 6000), 0.3


SOUNDS = {"loop_inferno_b10_room": loop_inferno_b10_room, **{f"inferno_b10_glass_{i}": lambda i=i: _glass(i) for i in (1, 2, 3)}}
if __name__ == "__main__":
    for name, make in SOUNDS.items():
        x, peak = make()
        save(name, x, peak)
        print(name, round(len(x) / RATE, 1), "s, loudness", round(20 * np.log10(np.sqrt(np.mean((x / np.abs(x).max() * peak) ** 2))), 1), "dB")
