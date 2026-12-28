#!/usr/bin/env python3
"""Makes the sound of B15, the hall of files: the draft behind the walls. Its fires are loop_b15_fires, from finale_b15.py.

  tools/audio/inferno_b15.py
"""
from synth import *


def loop_inferno_b15_draft():
    """Air is drawn deep into the wall, and iron ticks as it warms."""
    long = 20.0
    t = times(long)
    wave = lambda k, phase: .5 + .5 * np.sin(2 * np.pi * k * t / long + phase)
    low = seamless(band(noise(long + 2), 45, 130), 2.0) * 2.2
    pipe = seamless(band(noise(long + 2), 150, 210, 3), 2.0) * 1.6
    high = seamless(band(noise(long + 2), 300, 1100), 2.0) * .12
    out = low * (.6 + .4 * wave(2, 0)) + pipe * (.2 + .8 * wave(3, 2.0)) ** 1.5 + high * (.4 + .6 * wave(5, 1.0))
    for _ in range(11):
        tick = room(ring(dice.uniform(700, 1900), [(1, 1, .05), (2.7, .5, .03), (5.1, .2, .02)], .2), 1.2, .5, 3000)
        i = (np.arange(len(tick)) + dice.integers(0, len(out))) % len(out)
        out[i] += tick * dice.uniform(.05, .22)
    return out


if __name__ == "__main__":
    save("loop_inferno_b15_draft", loop_inferno_b15_draft(), .5)
