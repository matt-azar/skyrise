#!/usr/bin/env python3
"""Makes the sounds of the camera workshop on the security floor.

  tools/audio/security_workshop.py               Make whatever is missing
  tools/audio/security_workshop.py NAME...       Make these again
"""
import sys

from synth import *


def security_workshop_latch():
    return mix(0.35, (0, decay(noise(0.03), 0.02), 0.6), (0.01, ring(1450, METAL, 0.2), 0.3), (0.09, ring(620, WOOD, 0.2), 0.8))


def security_workshop_click():
    return mix(0.12, (0, decay(noise(0.02), 0.008, 0.0005), 0.8), (0.004, ring(2100, WOOD, 0.08), 0.5))


def security_workshop_tube():
    x = mix(0.5, (0, ring(2600, GLASS, 0.4), 0.35), (0.1, decay(band(noise(0.08), 900, 5000), 0.05), 0.4), (0.16, ring(420, WOOD, 0.2), 0.9))
    return x


def security_workshop_wipe():
    n = 0.55
    squeak = sine(slide(1250, 1750, n) + 30 * sine(23, n), n) * 0.12
    return shape(band(noise(n), 900, 5200) * (0.5 + 0.5 * np.sin(np.linspace(0, 3 * np.pi, int(n * RATE))) ** 2) * 0.6 + squeak, 0.06, 0.15)


def security_workshop_stamp():
    return mix(0.5, (0, ring(150, WOOD, 0.3), 1.0), (0, decay(noise(0.05), 0.03), 0.5), (0.18, ring(900, METAL, 0.3), 0.25))


def security_workshop_drawer():
    n = 0.4
    return mix(0.5, (0, shape(band(noise(n), 200, 1800), 0.05, 0.1), 0.5), (0.3, ring(260, WOOD, 0.2), 0.8), (0.31, ring(3100, GLASS, 0.15), 0.06))


def security_workshop_solder():
    n = 0.9
    crackle = noise(n) * (dice.uniform(0, 1, int(n * RATE)) > 0.985)
    return decay(band(noise(n), 2500, 9000) * 0.35 + band(crackle, 1500, 8000) * 1.6, 0.7, 0.04)


def security_workshop_drill():
    n = 1.7
    bite = shape(np.ones(int(0.9 * RATE)), 0.2, 0.2)
    pitch = 118 * np.ones(int(n * RATE)); a = int(0.4 * RATE); pitch[a:a + len(bite)] -= 26 * bite
    motor = sum(sine(pitch * k, n) / k for k in (1, 2, 3, 5, 8))
    return shape(motor * 0.3 + mix(n, (0.4, band(noise(0.9), 1800, 7000) * bite, 0.6)), 0.1, 0.25)


def security_workshop_motor():
    n = 0.45
    return shape(sum(sine(k * slide(150, 190, n), n) / k for k in (1, 2, 4, 7)) * 0.4 + band(noise(n), 600, 3000) * 0.15, 0.05, 0.12)


def loop_security_workshop_scope():
    """A power transformer that would like to be noticed."""
    n = 5.0
    x = sum(sine(60 * k, n) * a for k, a in ((1, 0.4), (2, 1.0), (4, 0.5), (6, 0.2), (10, 0.08)))
    return seamless(x + band(noise(n), 3000, 9000) * 0.03, 1.0)


def main():
    made = {name: each for name, each in globals().items() if name.startswith(("security_", "loop_security_"))}
    for name in sys.argv[1:] or [name for name in made if not (OUT / f"{name}.ogg").exists()]:
        save(name, made[name](), 0.6)
        print(name)


if __name__ == "__main__":
    main()
