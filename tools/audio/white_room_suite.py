#!/usr/bin/env python3
"""Makes the sounds of the white room's suite in art/sounds.

  tools/audio/white_room_suite.py          Make whatever is missing
  tools/audio/white_room_suite.py NAME     Make these again
"""
import sys

from synth import *


def chime(pitch, seconds, loud=1.0):
    return ring(pitch, GLASS, seconds, 0.01) * loud


def white_room_suite_tip():
    """A wine glass rocks on its foot, once too far, and rolls."""
    out = silence(1.15)
    for start, pitch, loud in ((0.0, 2250, 1.0), (0.2, 1980, 0.5), (0.36, 2060, 0.42), (0.48, 1940, 0.36), (0.57, 2010, 0.34), (0.8, 1500, 0.8)):
        out += mix(1.15, (start, chime(pitch, 0.5) + band(noise(0.5), 1800, 6000) * np.exp(-times(0.5) * 160) * 0.8, loud))
    roll = band(noise(0.32), 900, 3200) * np.sin(np.linspace(0, np.pi, int(0.32 * RATE))) * (1 + 0.6 * np.sin(2 * np.pi * 34 * times(0.32)))
    return out + mix(1.15, (0.8, roll, 0.35))


def white_room_suite_break():
    """The glass, and then every piece of it, in a large quiet room."""
    long = 2.6
    out = mix(long, (0.0, band(noise(0.09), 1400, 14000) * np.exp(-times(0.09) * 55), 1.6), (0.0, sine(slide(420, 190, 0.08), 0.08) * np.exp(-times(0.08) * 50), 0.7))
    for i in range(34): # The burst.
        out += mix(long, (dice.uniform(0, 0.05), chime(dice.uniform(1900, 7800), 0.7), dice.uniform(0.08, 0.3)))
    for i in range(46): # Pieces landing, fewer and fewer.
        start = 0.14 + 1.25 * dice.uniform(0, 1) ** 1.9
        out += mix(long, (start, ring(dice.uniform(2600, 9200), [(1, 1, 0.12), (2.4, 0.5, 0.07), (4.1, 0.25, 0.04)], 0.25), dice.uniform(0.05, 0.22) * (1.5 - start)))
    for i in range(9): # One of them spins, and stops.
        out += mix(long, (1.28 + 0.62 * (1 - 0.8 ** i), ring(3350, [(1, 1, 0.1), (2.3, 0.4, 0.05)], 0.2), 0.1 * 0.9 ** i))
    return room(out, 2.8, 0.55, 7000)


def white_room_suite_cane():
    return ring(620, WOOD, 0.3) + ring(2400, METAL, 0.3) * 0.12 + band(noise(0.3), 100, 500) * np.exp(-times(0.3) * 40)


def loop_white_room_suite_clock():
    out = silence(4.0)
    for i in range(8):
        out += mix(4.0, (i * 0.5 + 0.01, ring(2700 if i % 2 else 2300, [(1, 1, 0.03), (1.7, 0.6, 0.02), (0.31, 0.5, 0.04)], 0.12) + band(noise(0.12), 1500, 6000) * np.exp(-times(0.12) * 260), 0.8))
    return out


QUIET = {"white_room_suite_break": 0.9, "loop_white_room_suite_clock": 0.4}
MADE = [f for name, f in list(globals().items()) if name.startswith(("white_room_suite_", "loop_white_room_suite_"))]
if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), QUIET.get(name, 0.7))
            print(name)
