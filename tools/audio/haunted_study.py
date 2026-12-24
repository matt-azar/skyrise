#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's library and secret study.
Run it once; name sounds to make only those again.
"""
import sys

import numpy as np
from synth import *


def haunted_study_turn():
    """A marble bust turning on its stand."""
    grind = band(noise(0.7), 120, 900) * (0.6 + 0.4 * np.sin(times(0.7) * 60))
    return mix(1.0, (0, shape(grind, 0.08, 0.2), 0.8), (0.62, ring(210, WOOD, 0.15), 0.4))


def haunted_study_suited():
    """A catch falling inside a stand, and a small bell under it."""
    return mix(1.6, (0, ring(480, WOOD, 0.08), 0.8), (0.03, ring(1250, METAL, 0.15), 0.4), (0.06, ring(740, BELL, 1.3), 0.25))


def haunted_study_slide():
    """A book drawn along a shelf."""
    return shape(band(noise(0.5), 500, 3200), 0.16, 0.2) * 0.6


def haunted_study_flap():
    """Covers and pages beating once, like a large slow moth."""
    return mix(0.5, (0, shape(band(noise(0.3), 200, 1800), 0.09, 0.18), 0.9), (0.05, shape(band(noise(0.22), 2500, 8000), 0.04, 0.16), 0.25))


def haunted_study_burn():
    """Heavy paper catching all at once."""
    rush = shape(band(noise(2.2), 150, 2400), 0.25, 1.6)
    parts = [(0, rush, 0.8)]
    for i in range(26):
        parts.append((0.15 + float(dice.random()) * 1.7, decay(band(noise(0.03), 1500, 9000), 0.012), 0.5))
    return mix(2.4, *parts)


def loop_haunted_study_moth():
    """Small dry wings."""
    long = 2.0
    beat = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 14 * times(long)))
    return band(noise(long) * beat * (0.7 + 0.3 * np.sin(2 * np.pi * times(long) / long)), 900, 5000)


def loop_haunted_study_site():
    """Hammers and a hoist, a long way down a shaft."""
    long = 8.0
    parts = [(0, band(noise(long), 40, 130), 0.25)]
    for start, pitch in ((0.4, 330), (1.05, 330), (1.7, 340), (2.9, 250), (4.1, 330), (4.75, 335), (5.4, 330), (6.6, 262)):
        parts.append((start, ring(pitch, METAL, 0.5), 0.4))
    return band(mix(long, *parts), 60, 1100)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_study" in name and (not wanted or name in wanted):
            save(name, made(), 0.7)
            print("made", name)


if __name__ == "__main__":
    main()
