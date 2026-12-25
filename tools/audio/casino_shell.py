#!/usr/bin/env python3
"""Makes the sounds of the Desert Comet's great comet. Name some to make only those again."""
import sys

from synth import *


def casino_star():
    """A star coming on: a small high bell and its fifth."""
    return room(mix(1.8, (0, ring(1318, BELL, 1.6), 0.7), (0.09, ring(1976, BELL, 1.5), 0.5), (0.2, ring(2637, BELL, 1.2), 0.25)), 1.4, 0.3)


def casino_comet():
    """The comet's return: a run of bells upward over a slow swell."""
    notes = [523, 659, 784, 988, 1175, 1318, 1568, 1976, 2349, 2637]
    swell = band(noise(6.0), 200, 1400) * np.sin(np.pi * np.linspace(0, 1, int(6.0 * RATE))) ** 2
    return room(mix(8.0, (0, swell, 0.3), *[(0.3 + i * 0.22, ring(n, BELL, 3.0), 0.5) for i, n in enumerate(notes)], *[(3.2 + i * 0.05, ring(n, BELL, 3.5), 0.3) for i, n in enumerate(notes[::2])]), 2.4, 0.4)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
