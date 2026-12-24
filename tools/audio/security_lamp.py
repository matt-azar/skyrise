#!/usr/bin/env python3
"""Makes the sounds of the lamp deck on the security floor.

  tools/audio/security_lamp.py                          Make whatever is missing
  tools/audio/security_lamp.py security_lamp_shutter    Make these again
"""
import sys

from synth import *


def loop_security_lamp_hum():
    """A carbon arc: mains hum and a little spit."""
    t = times(6.0)
    x = sum(np.sin(2 * np.pi * 120 * h * t + h) / h ** 1.4 for h in range(1, 8)) * 0.5
    x += band(noise(6.0), 1500, 6000) * 0.12
    for i in range(22):
        at = int(dice.uniform(0, 5.8) * RATE)
        pop = decay(band(noise(0.03), 1800, 7000), 0.008) * dice.uniform(0.2, 0.7)
        x[at:at + len(pop)] += pop
    return seamless(x, 1.0)


def loop_security_lamp_gear():
    """The carriage on its rail."""
    parts = [(0.0, band(noise(3.0), 90, 420) * 0.8, 1)]
    parts += [(i * 0.125, mix(0.05, (0, ring(700, METAL, 0.05), 0.3), (0, decay(band(noise(0.03), 500, 3000), 0.01), 0.7)), 0.35) for i in range(24)]
    x = mix(3.0, *parts)
    return seamless(x, 0.5)


def security_lamp_shutter():
    slat = lambda f: mix(0.12, (0, ring(f, METAL, 0.08), 0.4), (0, decay(band(noise(0.06), 600, 5000), 0.02), 1))
    return mix(0.25, *[(0.012 * i, slat(620 + 40 * i), 0.8) for i in range(6)])


def security_lamp_filter():
    return mix(0.4, (0, band(noise(0.18), 800, 3500) * np.linspace(0.2, 1, int(0.18 * RATE)), 0.4), (0.18, ring(1300, GLASS, 0.2), 0.4), (0.18, decay(band(noise(0.05), 300, 2500), 0.02), 1))


def security_lamp_switch():
    return room(mix(0.4, (0, ring(230, METAL, 0.3), 0.9), (0, decay(band(noise(0.1), 150, 2500), 0.04), 1)), 0.8, 0.3)


def loop_security_lamp_siren():
    """One turn after another of a siren with a sock in it. The game sets the pitch."""
    t = times(4.0)
    f = 440.0
    x = sum(np.sin(2 * np.pi * f * h * t) / h ** 1.3 for h in range(1, 7))
    x = band(x, 200, 1100, 3) * (0.9 + 0.1 * np.sin(2 * np.pi * 11 * t)) + band(noise(4.0), 200, 900) * 0.25
    return seamless(x, 1.0)


def security_lamp_knock():
    """From the far side of the yard."""
    hit = mix(0.2, (0, ring(210, WOOD, 0.15), 1), (0, ring(640, METAL, 0.15), 0.25))
    return room(mix(0.7, (0, hit, 1), (0.28, hit, 0.8)), 1.8, 0.7, 2500)


def security_lamp_scrape():
    t = times(0.7)
    return room(shape(band(noise(0.7), 500, 1800) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * t)), 0.1, 0.2), 1.8, 0.7, 2500)


def security_lamp_tap():
    return room(mix(1.0, *[(0.16 * i, ring(1500, WOOD, 0.08), 1) for i in range(4)]), 1.8, 0.7, 3000)


def security_lamp_blink():
    return room(mix(0.2, (0, decay(band(noise(0.04), 900, 5000), 0.01), 1), (0, ring(1800, METAL, 0.08), 0.3)), 1.5, 0.5, 3500)


QUIET = {"loop_security_lamp_hum": 0.35, "loop_security_lamp_gear": 0.4}


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if name.startswith(("security_", "loop_security_")) and callable(made)]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
