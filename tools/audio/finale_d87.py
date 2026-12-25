#!/usr/bin/env python3
"""The Moon's sounds: art/sounds/d87_*.ogg and loop_d87_pearl.ogg.

  tools/audio/finale_d87.py [bead breath rise rest mirror pearl]
"""
import sys

from finale import LONG, circle, hill, swell
from synth import *

SCALE = (293.66, 440.0, 587.33, 659.26, 880.0, 1174.66) # An open fifth with a second in it, as in the bed of Paradiso.


def glass(pitch, seconds, loud=1.0, soft=0.004):
    """Water in a thin bowl, struck: few partials, each beating against its twin."""
    t, x = times(seconds), 0
    for part, much, long in ((1, 1, 1.0), (2.756, 0.32, 0.55), (5.4, 0.1, 0.25), (8.9, 0.03, 0.12)):
        for apart in (-0.4, 0.5):
            x = x + np.sin(2 * np.pi * (pitch * part + apart) * t) * much * np.exp(-t / (long * seconds * 0.3)) * 0.5
    return x * np.minimum(t / soft, 1) * loud


def bead():
    t = times(0.09)
    drop = np.sin(2 * np.pi * np.cumsum(500 + 1500 * (t / 0.09) ** 2) / RATE) * np.exp(-t * 45) * 0.35
    save("d87_bead", shape(room(mix(4.2, (0, glass(880, 4.0), 0.8), (0, drop, 0.6)), 2.6, 0.3, 5200, tail=False), 0.001, 0.8), 0.5, 3)


def breath():
    """A breath drawn in, a rush of air that thins out, and then nothing."""
    own, t = np.random.default_rng(87), times(3.6)
    air = own.uniform(-1, 1, len(t))
    drawn = band(air, 500, 2600) * np.interp(t, [0, 0.12, 0.42, 0.55, 3.6], [0, 0.35, 0.8, 0, 0])
    rush = (band(air, 90, 420) * 1.5 + band(air, 420, 1300) * 0.5) * np.interp(t, [0, 0.4, 1.5, 2.4, 3.6], [0, 0.1, 1, 0.2, 0]) ** 1.4
    low = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.4, 2.2, 3.6], [98, 92, 49, 46])) / RATE) * np.interp(t, [0, 0.4, 1.4, 3.6], [0, 0.4, 0.7, 0])
    save("d87_breath", shape(room(drawn * 0.7 + rush + low * 0.5, 1.8, 0.2, 2400, tail=False), 0.02, 0.8), 0.6, 3)


def rise():
    """Voices of glass, each a step higher than the one before, over some twenty seconds."""
    long = 23.0
    t, x = times(long), 0
    for i, (pitch, begin) in enumerate(((146.83, 0), (220.0, 1.2), (293.66, 3.4), (329.63, 6.0), (440.0, 8.4), (587.33, 11.0), (659.26, 13.2), (880.0, 15.2), (1174.66, 16.8))):
        s = np.maximum(t - begin, 0)
        loud = np.minimum(s / 3.2, 1) ** 1.5 * np.interp(t, [0, 17.5, long], [1, 1, 0]) ** 1.5 * (0.9 ** i)
        for apart, turn in ((-0.35, 0.21), (0.0, 0.33), (0.45, 0.27)):
            x = x + np.sin(2 * np.pi * (pitch + apart) * s + 0.35 * np.sin(2 * np.pi * turn * s)) * loud / 3
            x = x + np.sin(4 * np.pi * (pitch + apart) * s) * loud * 0.05
    own = np.random.default_rng(4)
    bells = [(own.uniform(4, 18.5), glass(SCALE[own.integers(1, 6)] * 2, 3.0, 1, 0.01), 0.09 * own.uniform(0.4, 1)) for _ in range(26)]
    air = band(own.uniform(-1, 1, len(t)), 900, 4200) * np.interp(t, [0, 9, 13.5, 17, long], [0, 0.05, 0.22, 0.06, 0]) # The cloud.
    save("d87_rise", shape(room(x * 0.5 + mix(long, *bells)[: len(t)] + air, 3.2, 0.35, 4200, tail=False), 0.4, 2.5), 0.55, 3)


def rest():
    x = mix(4.6, (0.0, glass(293.66, 4.2, 1, 0.05), 0.7), (0.12, glass(440, 4.2, 1, 0.05), 0.45), (0.3, glass(659.26, 3.8, 1, 0.05), 0.25))
    save("d87_rest", shape(room(x, 2.8, 0.32, 3600, tail=False), 0.02, 1.0), 0.45, 3)


def mirror():
    own, t = np.random.default_rng(2), times(1.7)
    turn = band(own.uniform(-1, 1, len(t)), 700, 2600) * np.interp(t, [0, 0.2, 1.1, 1.5, 1.7], [0, 0.6, 1, 0, 0]) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t)) * 0.12
    x = mix(2.2, (0, turn, 1), (0.03, ring(1720, [(1, 1, 0.2), (2.6, 0.4, 0.1)], 0.4), 0.08), (1.45, ring(1180, [(1, 1, 0.35), (2.4, 0.4, 0.2), (4.1, 0.2, 0.1)], 0.7), 0.16))
    save("d87_mirror", shape(room(x, 1.6, 0.25, 4200, tail=False), 0.004, 0.4), 0.35, 3)


def pearl():
    """The inside of the shell: a rubbed glass far off that comes and goes, and air."""
    t, x = times(LONG), 0
    own = np.random.default_rng(31)
    for i, pitch in enumerate(SCALE):
        for apart in (-3, 1):
            turns = round(pitch * LONG) + apart
            x = x + np.sin(2 * np.pi * turns * t / LONG + own.random() * 6.28) * swell(LONG, 0.0, i * 7 + apart + 10, 4) ** 2 * 0.8 ** i
    x = x / np.std(x) + circle(LONG, hill(600, 1500, 2), 8) * swell(LONG, 0.2, 5, 4) * 0.22
    save("loop_d87_pearl", x, 0.4, 2)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["bead", "breath", "rise", "rest", "mirror", "pearl"]:
        globals()[name]()
