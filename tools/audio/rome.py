#!/usr/bin/env python3
"""Makes the weather and fire of the Julius Caesar floor in art/sounds.

  tools/audio/rome.py          Make whatever is missing
  tools/audio/rome.py NAME     Make these again
"""
import sys

from synth import *


def thunder(seconds, crack, rolls):
    """A crack, and then its echoes off the hills, each lower and longer."""
    out = silence(seconds)
    if crack:
        out[: int(0.5 * RATE)] += decay(band(noise(0.5), 300, 5000), 0.18) * crack
    for i in range(rolls):
        start, long = i * seconds / rolls * 0.62 * dice.uniform(0.7, 1.2), dice.uniform(1.2, 2.8)
        roll = band(noise(long), 28, dice.uniform(90, 260)) * np.interp(np.linspace(0, 9, int(long * RATE)), np.arange(10), dice.uniform(0.3, 1, 10))
        out = mix(seconds, (0, out, 1), (start, shape(roll, 0.12, long * 0.7), 2.4 / (1 + i * 0.35)))
    return shape(room(out, 2.5, 0.5, 900), 0.01, 2.0)


def rome_thunder_1():
    return thunder(6, 0.5, 5)


def rome_thunder_2():
    return thunder(8, 0.0, 7)


def rome_thunder_3():
    return thunder(7, 0.2, 6)


def rome_light():
    """A flame taking."""
    x = band(noise(0.7), 250, 2600) * np.interp(times(0.7), [0, 0.08, 0.2, 0.7], [0, 1, 0.4, 0])
    return x + mix(0.7, (0.0, decay(band(noise(0.06), 1500, 7000), 0.03), 0.8))


def rome_snuff():
    return shape(band(noise(0.35), 700, 5000), 0.02, 0.3)


def loop_rome_fire():
    """A brazier: a low flutter and dry snaps."""
    x = band(noise(9), 60, 500) * np.interp(times(9), np.arange(0, 9.01, 0.09), dice.uniform(0.4, 1, 101))
    for _ in range(46):
        x = mix(9, (0, x, 1), (dice.uniform(0, 8.8), decay(band(noise(0.05), 1200, 8000), dice.uniform(0.008, 0.03)), dice.uniform(0.3, 1.6)))
    return seamless(x, 1.0)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_", "loop_rome"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
