#!/usr/bin/env python3
"""Makes the sounds of the new B18: a slow wind that comes down the shaft, and ice that gives.

  tools/audio/inferno_b18.py
"""
from synth import *


def loop_inferno_b18_wind():
    long = 22.0
    t = times(long)
    turn = lambda n, p: 0.5 + 0.5 * np.sin(2 * np.pi * n * t / long + p)
    x = band(noise(long), 35, 150) * 2.6 * (0.6 + 0.4 * turn(2, 0)) + band(noise(long), 150, 480) * 0.8 * (0.35 + 0.65 * turn(3, 1.0))
    for f, n, p in ((290, 2, 0.4), (435, 3, 2.2), (610, 2, 4.0)): # It sounds in the steel.
        x += band(noise(long), f * 0.965, f * 1.035) * 0.8 * turn(n, p) ** 3
    x += band(noise(long), 3000, 8000) * 0.05 * turn(4, 1.0) ** 2
    return seamless(room(x, 3.2, 0.4, 2200, False), 2.5), 0.7


def _ice(seed):
    r = np.random.default_rng(seed)
    f = r.uniform(150, 260)
    fall = decay(sine(slide(f * 5, f, 1.6, 0.22), 1.6), 0.9, 0.003) # The high tones arrive first through ice.
    crack = decay(band(noise(0.2), 900, 6000), 0.05, 0.001)
    return room(mix(3.2, (0.0, crack, 0.5), (0.01, fall, 0.6), (r.uniform(.3, .7), crack, 0.2), (r.uniform(.5, .9), fall, 0.25)), 3.0, 0.8, 3000), 0.5


SOUNDS = {"loop_inferno_b18_wind": loop_inferno_b18_wind, **{f"inferno_b18_ice_{i}": lambda i=i: _ice(i) for i in (1, 2, 3)}}
if __name__ == "__main__":
    for name, make in SOUNDS.items():
        x, peak = make()
        save(name, x, peak)
        print(name, round(len(x) / RATE, 1), "s, loudness", round(20 * np.log10(np.sqrt(np.mean((x / np.abs(x).max() * peak) ** 2))), 1), "dB")
