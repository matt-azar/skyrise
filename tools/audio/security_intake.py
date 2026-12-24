#!/usr/bin/env python3
"""Makes the sounds of the security floor's visitor processing.

  tools/audio/security_intake.py              Make whatever is missing
  tools/audio/security_intake.py NAME ...     Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def clunk(pitch, seconds=0.3, dull=1800):
    return mix(seconds, (0, ring(pitch, METAL, seconds), 0.6), (0, decay(band(noise(0.1), 120, dull), 0.04), 1.0))


def security_intake_ticket():
    n = 0.2
    zip_ = shape(band(noise(n), 1800, 9000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 70 * times(n)))), 0.01, 0.03)
    return mix(0.45, (0, zip_, 0.8), (0.2, clunk(620, 0.2), 0.7))


def security_intake_chime():
    """Two soft bars, the lower one second."""
    bar = [(1, 1, 0.9), (2.76, 0.25, 0.3), (5.4, 0.08, 0.1)]
    return room(mix(1.7, (0, ring(784, bar, 1.1), 0.8), (0.42, ring(622, bar, 1.2), 1)), 0.9, 0.2)


def security_intake_clear():
    return mix(0.4, (0, shape(sine(880, 0.09), 0.005, 0.02), 0.6), (0.12, shape(sine(1175, 0.16), 0.005, 0.06), 0.6))


def security_intake_alarm():
    buzz = lambda n: shape(band(np.sign(sine(196, n)) * 0.6 + sine(392, n) * 0.4, 150, 2600), 0.006, 0.02)
    return mix(1.0, (0, buzz(0.2), 1), (0.28, buzz(0.2), 1), (0.56, buzz(0.3), 1))


def security_intake_drop():
    return mix(0.4, (0, decay(band(noise(0.08), 900, 6000), 0.03), 0.7), (0.05, clunk(840, 0.25, 4000), 0.6), (0.13, clunk(900, 0.2, 4000), 0.25))


def security_intake_press():
    """A lever, a motor thinking about it, and a heavy stamp."""
    n = 1.9
    t = times(n)
    motor = shape(sum(np.sin(2 * np.pi * f * t) * a for f, a in ((58, 0.6), (116, 0.5), (174, 0.3), (348, 0.12))) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t)), 0.2, 0.3)
    return mix(2.7, (0, clunk(260, 0.4), 0.9), (0.3, motor + band(noise(n), 300, 1500) * 0.08, 0.5), (2.1, clunk(110, 0.5, 900), 1.2), (2.12, decay(band(noise(0.3), 2000, 9000), 0.12), 0.25))


def security_intake_ink():
    n = 0.5
    return shape(band(noise(n), 200, 2400) * (0.6 + 0.5 * np.sin(2 * np.pi * 14 * times(n))), 0.05, 0.1)


def security_intake_shutter():
    slats = [(0.02 + i * 0.052, clunk(300 + 30 * dice.random(), 0.12, 3000), 0.35 + 0.2 * dice.random()) for i in range(16)]
    return mix(1.3, (0, shape(band(noise(0.9), 200, 2600), 0.05, 0.1), 0.35), *slats, (0.88, clunk(150, 0.35), 1.0))


def loop_security_intake_belt():
    n = 5.0
    t = times(n)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 0.5), (120, 0.5), (240, 0.15))) + band(noise(n), 150, 900) * (0.35 + 0.15 * np.sin(2 * np.pi * 3 * t)) + sine(4100, n) * 0.015
    return seamless(x, 1.0)


QUIET = {"loop_security_intake_belt": 0.5}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name not in ("main", "clunk")]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
