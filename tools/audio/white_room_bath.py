#!/usr/bin/env python3
"""Makes the sounds of the white room's bathroom and wardrobe in art/sounds.

  tools/audio/white_room_bath.py          Make whatever is missing
  tools/audio/white_room_bath.py NAME     Make these again
"""
import sys

from synth import *

SILVER = [(1, 1, 0.5), (1.83, 0.6, 0.42), (2.71, 0.5, 0.35), (4.13, 0.4, 0.22), (5.9, 0.3, 0.15)]


def gusts(seconds, *spans):
    """Loudness that rises and falls once in each (start, length)."""
    curve = silence(seconds)
    for start, long in spans:
        i, n = int(start * RATE), int(long * RATE)
        hill = np.sin(np.linspace(0, np.pi, n)) ** 1.3
        curve[i:i + n] += hill[: len(curve) - i]
    return curve


def white_room_bath_cutlery():
    """A table being laid in the next room, by someone careful."""
    out = silence(5.6)
    for start, pitch, loud in ((0.2, 2050, 0.6), (0.33, 2700, 0.35), (1.15, 1880, 0.55), (1.62, 2480, 0.6), (1.7, 3100, 0.25), (3.0, 2210, 0.5), (3.9, 1760, 0.4)):
        out += mix(5.6, (start, ring(pitch, SILVER, 0.9, 0.01), loud))
        out += mix(5.6, (start, decay(band(noise(0.1), 400, 2500), 0.05), loud * 0.5))
    out += mix(5.6, (2.3, ring(620, GLASS, 0.8), 0.7), (4.7, ring(1340, GLASS, 0.9), 0.5))
    return room(band(out, 120, 4200), 1.6, 0.6, 3000)


def white_room_bath_splash():
    long = 1.5
    x = band(noise(long), 500, 6500) * gusts(long, (0.02, 0.35), (0.5, 0.4))
    for i in range(34):
        start = dice.choice([0.25, 0.8]) + dice.exponential(0.2)
        x += mix(long, (start, decay(sine(slide(dice.uniform(900, 1700), dice.uniform(1800, 2900), 0.05), 0.05), 0.04), dice.uniform(0.05, 0.3)))
    return room(x, 0.7, 0.25)


def white_room_bath_lather():
    long = 1.6
    x = band(noise(long), 900, 5000) * gusts(long, *[(0.02 + i * 0.25, 0.27) for i in range(6)])
    grain = np.abs(band(noise(long), None, 60))
    return x * (0.4 + grain / np.max(grain))


def white_room_bath_razor():
    long = 0.62
    x = band(noise(long), 2600, 9500) * gusts(long, (0.02, 0.55))
    crackle = (dice.uniform(0, 1, int(long * RATE)) > 0.9965) * dice.uniform(0.4, 1, int(long * RATE))
    return x * 0.5 + band(crackle, 1500, 8000) * gusts(long, (0.02, 0.55)) * 3


def white_room_bath_teeth():
    long = 2.2
    x = band(noise(long), 1800, 7500) * gusts(long, *[(0.02 + i * 0.17, 0.16) for i in range(12)])
    return x + band(x, 500, 1400) * 0.7


def white_room_bath_knock():
    """Knuckles on solid stone."""
    one = ring(210, [(1, 1, 0.07), (2.3, 0.6, 0.05), (4.9, 0.3, 0.03)], 0.3) + decay(band(noise(0.3), 300, 3000), 0.02) * 0.6
    return room(mix(0.7, (0.0, one, 1), (0.24, one, 0.7)), 0.6, 0.2)


def white_room_bath_lid():
    """Porcelain set on porcelain."""
    x = mix(0.8, (0.0, ring(1150, GLASS, 0.5), 0.6), (0.07, ring(1290, GLASS, 0.5), 0.4), (0.0, decay(band(noise(0.2), 600, 4000), 0.04), 0.6))
    return room(x, 0.6, 0.2)


def white_room_bath_drawer():
    long = 0.75
    x = band(noise(long), 200, 1700) * gusts(long, (0.0, 0.55))
    return x + mix(long, (0.5, ring(170, WOOD, 0.2), 0.9))


def white_room_bath_robe():
    long = 1.1
    return band(noise(long), 350, 4200) * gusts(long, (0.0, 0.5), (0.4, 0.35), (0.7, 0.35))


MADE = [f for name, f in list(globals().items()) if name.startswith(("white_room_bath_", "loop_white_room_bath_"))]
if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), 0.6)
            print(name)
