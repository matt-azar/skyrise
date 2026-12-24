#!/usr/bin/env python3
"""Makes the sounds of the security floor's break room.

  tools/audio/security_break.py              Make whatever is missing
  tools/audio/security_break.py NAME ...     Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def clunk(pitch, seconds=0.3, dull=1800):
    return mix(seconds, (0, ring(pitch, METAL, seconds), 0.6), (0, decay(band(noise(0.1), 120, dull), 0.04), 1.0))


def security_break_vend():
    """A coil turning, then something landing in the tray."""
    n = 1.1
    t = times(n)
    coil = shape(np.sin(2 * np.pi * 95 * t) * 0.5 + band(noise(n), 400, 2500) * (0.4 + 0.3 * np.sin(2 * np.pi * 21 * t)), 0.04, 0.05)
    return mix(1.8, (0, clunk(500, 0.2), 0.5), (0.1, coil, 0.5), (1.35, clunk(130, 0.4, 1500), 1.2), (1.5, clunk(170, 0.25, 1500), 0.4))


def loop_security_break_boil():
    n = 4.0
    bubbles = [(dice.uniform(0, n - 0.1), decay(sine(slide(260 + 300 * dice.random(), 700, 0.05), 0.05), 0.04), 0.3 + 0.3 * dice.random()) for i in range(130)]
    return seamless(band(noise(n), 200, 1700) * 0.45 + mix(n, *bubbles), 0.8)


def security_break_pop():
    """An electric kettle switching itself off."""
    return mix(0.3, (0, clunk(900, 0.15, 5000), 1), (0.03, clunk(420, 0.2), 0.5))


def security_break_dial():
    return mix(0.35, (0, shape(band(noise(0.25), 600, 5000), 0.02, 0.08) * 0.6, 1), (0, clunk(1300, 0.08, 6000), 0.5))


def security_break_flick():
    return mix(0.2, (0, decay(band(noise(0.1), 900, 6000), 0.03), 1), (0.05, decay(band(noise(0.08), 1500, 8000), 0.02), 0.5))


QUIET = {"loop_security_break_boil": 0.45}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name not in ("main", "clunk")]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
