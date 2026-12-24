#!/usr/bin/env python3
"""Makes the sounds of the guards' classroom on the security floor.

  tools/audio/security_training.py               Make whatever is missing
  tools/audio/security_training.py NAME...       Make these again
"""
import sys

from synth import *


def security_training_chalk():
    n = 0.3
    return shape(band(noise(n), 1600, 6500) * (0.6 + 0.4 * sine(38, n)) + mix(n, (0, ring(900, WOOD, 0.1), 0.8)), 0.004, 0.12)


def security_training_wipe():
    n = 0.8
    return shape(band(noise(n), 250, 1800) * (0.4 + 0.6 * np.abs(sine(2.6, n))), 0.08, 0.2)


def security_training_slide():
    return mix(0.55, (0, ring(700, METAL, 0.2), 0.4), (0.03, shape(band(noise(0.2), 400, 3000), 0.03, 0.05), 0.5), (0.27, ring(330, WOOD, 0.2), 1.0), (0.28, ring(1500, METAL, 0.2), 0.3))


def security_training_bell():
    return ring(1180, BELL, 1.4)


def security_training_right():
    return mix(0.7, (0, ring(784, BELL, 0.6), 0.6), (0.11, ring(1175, BELL, 0.6), 0.6))


def security_training_wrong():
    n = 0.38
    return shape(band(sum(sine(98 * k, n) / k for k in range(1, 12)), 90, 1500), 0.01, 0.06)


def security_training_button():
    return mix(0.14, (0, decay(noise(0.02), 0.008, 0.0005), 0.7), (0.005, ring(1300, WOOD, 0.1), 0.7))


def security_training_print():
    out = [(0.055 * i, decay(band(noise(0.035), 700, 5000), 0.02), 0.6 + 0.3 * (i % 3 == 0)) for i in range(20)]
    return mix(1.6, *out, (1.2, ring(170, WOOD, 0.3), 1.0))


def security_training_lid():
    return mix(0.45, (0, shape(band(noise(0.15), 200, 1200), 0.03, 0.06), 0.25), (0.14, ring(230, WOOD, 0.3), 1.0))


def security_training_pen():
    n = 0.7
    return shape(band(noise(n), 2200, 7000) * np.abs(sine(5.3, n)) ** 2, 0.04, 0.1)


def loop_security_training_fan():
    n = 5.0
    x = band(noise(n), 120, 1400) * 0.5 + sum(sine(118 * k, n) * a for k, a in ((1, 0.12), (2, 0.05), (3, 0.03)))
    return seamless(x, 1.0)


def main():
    made = {name: each for name, each in globals().items() if name.startswith(("security_", "loop_security_"))}
    for name in sys.argv[1:] or [name for name in made if not (OUT / f"{name}.ogg").exists()]:
        save(name, made[name](), 0.6)
        print(name)


if __name__ == "__main__":
    main()
