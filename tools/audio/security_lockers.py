#!/usr/bin/env python3
"""Makes the sounds of the security floor's locker room.

  tools/audio/security_lockers.py              Make whatever is missing
  tools/audio/security_lockers.py NAME ...     Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def clunk(pitch, seconds=0.3, dull=1800):
    return mix(seconds, (0, ring(pitch, METAL, seconds), 0.6), (0, decay(band(noise(0.1), 120, dull), 0.04), 1.0))


def security_lockers_open():
    rattle = [(0.12 + i * 0.045, clunk(210 + 60 * dice.random(), 0.2), 0.28 / (1 + i * 0.4)) for i in range(5)]
    return room(mix(0.8, (0, clunk(640, 0.15, 4000), 0.8), *rattle), 0.4, 0.15)


def security_lockers_close():
    rattle = [(0.08 + i * 0.04, clunk(190 + 60 * dice.random(), 0.2), 0.3 / (1 + i * 0.5)) for i in range(4)]
    return room(mix(0.8, (0, clunk(170, 0.45, 2200), 1.1), *rattle), 0.4, 0.2)


def security_lockers_click():
    return mix(0.1, (0, decay(band(noise(0.04), 1500, 8000), 0.01), 1), (0.012, ring(1900, WOOD, 0.06), 0.6))


def security_lockers_punch():
    """A time clock: the ratchet, the hammer, and its small bell."""
    return mix(0.9, (0, clunk(480, 0.12), 0.5), (0.1, clunk(140, 0.35, 1600), 1.2), (0.16, ring(2100, BELL, 0.6), 0.25))


def loop_security_lockers_brush():
    n = 4.0
    t = times(n)
    return seamless(sum(np.sin(2 * np.pi * f * t) * a for f, a in ((75, 0.4), (150, 0.4), (300, 0.12))) + band(noise(n), 900, 5200) * (0.35 + 0.12 * np.sin(2 * np.pi * 12.5 * t)), 0.8)


QUIET = {"loop_security_lockers_brush": 0.5}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name not in ("main", "clunk")]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
