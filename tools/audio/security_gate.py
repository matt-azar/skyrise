#!/usr/bin/env python3
"""Makes the sounds of the gatehouse on the security floor.

  tools/audio/security_gate.py                       Make whatever is missing
  tools/audio/security_gate.py security_gate_bell    Make these again
"""
import sys

from synth import *


def security_gate_bell():
    bell = [(0.5, 0.5, 2.6), (1, 1, 2.2), (1.2, 0.5, 1.6), (1.5, 0.3, 1.1), (2, 0.6, 1.2), (2.67, 0.3, 0.6), (3.4, 0.2, 0.4), (5.1, 0.12, 0.2)]
    return room(mix(3.0, (0, ring(590, bell, 3.0, 0.002), 1), (0, decay(band(noise(0.03), 1500, 7000), 0.01), 0.4)), 1.6, 0.35)


def security_gate_buzz():
    t = times(0.55)
    x = np.sign(np.sin(2 * np.pi * 118 * t)) * 0.6 + np.sin(2 * np.pi * 236 * t) * 0.3
    return shape(band(x, 200, 2600), 0.01, 0.03)


def security_gate_key():
    return mix(0.6, *[(0.05 * i + 0.02 * dice.random(), ring(dice.uniform(2200, 4600), METAL, 0.25), 0.7 - 0.08 * i) for i in range(7)])


def security_gate_dial():
    parts = [(0.05 * i, decay(band(noise(0.02), 1500, 6000), 0.005), 0.4) for i in range(8)]
    parts += [(0.55 + 0.1 * i, mix(0.04, (0, ring(1900, METAL, 0.03), 0.4), (0, decay(band(noise(0.02), 900, 4000), 0.006), 1)), 0.7) for i in range(8)]
    return mix(1.5, *parts, (1.4, ring(520, METAL, 0.1), 0.5))


def security_gate_pen():
    parts = []
    for i in range(9):
        long = dice.uniform(0.05, 0.13)
        parts.append((0.1 * i, shape(band(noise(long), 2500, 7000), 0.01, 0.03), dice.uniform(0.4, 1)))
    return mix(1.1, *parts)


def security_gate_switch():
    return mix(0.2, (0, ring(480, METAL, 0.12), 0.5), (0, decay(band(noise(0.05), 400, 4500), 0.015), 1))


QUIET = {"security_gate_buzz": 0.4, "security_gate_pen": 0.35}


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if name.startswith(("security_", "loop_security_")) and callable(made)]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
