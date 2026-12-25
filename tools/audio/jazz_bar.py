#!/usr/bin/env python3
"""Makes the sounds of the Lull's bar.

  tools/audio/jazz_bar.py                 Makes the ones that are missing
  tools/audio/jazz_bar.py jazz_bar_crash  Makes these again
"""
import sys

import numpy as np

from synth import *


def jazz_bar_slip():
    """A slip of paper pushed onto a spike."""
    rustle = shape(band(noise(0.22), 1800, 9000) * (0.5 + 0.5 * np.abs(band(noise(0.22), high=60)) * 6), 0.02, 0.08)
    return mix(0.6, (0, rustle, 0.7), (0.19, decay(band(noise(0.05), 900, 5000), 0.02), 1.0), (0.2, ring(2900, METAL, 0.3), 0.12))


def _clatter(length, count, start, end, low, high, loud=1.0):
    out = silence(length)
    for at in np.sort(dice.uniform(start, end, count)):
        f = dice.uniform(low, high)
        hit = ring(f, GLASS, 0.35, 0.03) * decay(np.ones(int(0.35 * RATE)), dice.uniform(0.08, 0.3)) * 0.5 + decay(band(noise(0.35), 2500, 11000), dice.uniform(0.03, 0.12)) * 0.8
        out += mix(length, (at, hit, loud * dice.uniform(0.35, 1.0)))
    return out


def jazz_bar_crash():
    """Shelves tip, bottles slide, and all of it goes down a brick chute and breaks far below."""
    long = 4.6
    creak = shape(sum(sine(slide(p, p * 0.8, 0.5), 0.5) for p in (190, 283, 377)) * band(noise(0.5), high=40) * 5, 0.05, 0.2)
    slidings = mix(long, *[(0.1 + i * 0.075, shape(band(noise(0.45), 900, 5200), 0.1, 0.25), 0.22) for i in range(9)])
    near = _clatter(long, 34, 0.25, 1.6, 1500, 3600, 0.5)
    far = band(_clatter(long, 60, 0.95, 2.9, 900, 2600, 0.9), high=2600) + mix(long, *[(t, decay(band(noise(0.4), 60, 380), 0.2), dice.uniform(0.6, 1.4)) for t in dice.uniform(0.9, 2.6, 16)])
    last = mix(long, (3.35, ring(1900, GLASS, 0.5), 0.35), (3.52, ring(2100, GLASS, 0.4), 0.2), (3.64, ring(2050, GLASS, 0.3), 0.12)) # One that took its time.
    return mix(long, (0, creak, 0.35)) + slidings + near + room(far + last, 1.3, 0.6, 2400)[: int(long * RATE)]


def jazz_bar_shelves_up():
    out = silence(1.7)
    for i in range(9):
        out += mix(1.7, (0.05 + i * 0.11, decay(band(noise(0.12), 150, 1600), 0.05) + ring(330 + 20 * i, WOOD, 0.12), 0.8), (0.1 + i * 0.11, ring(dice.uniform(2200, 3400), GLASS, 0.3), 0.16))
    return room(out, 0.5, 0.2)


def jazz_bar_panels():
    """Seventeen panels turn over, one after another, on brass pins."""
    out = silence(1.9)
    for i in range(17):
        out += mix(1.9, (0.04 + i * 0.07, decay(band(noise(0.1), 200, 2600), 0.035) + ring(260 + 9 * i, WOOD, 0.1) * 0.8, dice.uniform(0.6, 1)))
    out += mix(1.9, (0, shape(band(noise(1.4), 300, 1400), 0.2, 0.5), 0.14), (1.35, decay(band(noise(0.25), 90, 900), 0.09), 1.6))
    return room(out, 0.5, 0.2)


def jazz_bar_buzzer():
    """Three short ones, from the doorman."""
    t = times(0.26)
    one = shape(np.sign(np.sin(2 * np.pi * 118 * t)) * 0.5 + band(noise(0.26), 1500, 5000) * np.sign(np.sin(2 * np.pi * 118 * t)) * 0.8, 0.004, 0.03)
    return room(band(mix(1.4, (0, one, 1), (0.4, one, 1), (0.8, np.concatenate([one, one]), 1)), 180, 5500), 0.3, 0.12)


def jazz_bar_lever():
    return room(mix(0.7, (0, shape(band(noise(0.18), 600, 3500), 0.05, 0.05), 0.25), (0.17, ring(640, METAL, 0.3), 0.5), (0.18, decay(band(noise(0.1), 80, 900), 0.05), 1.2), (0.3, ring(410, METAL, 0.25), 0.25)), 0.4, 0.15)


def jazz_bar_knock():
    """Knuckles on a door across the room: two, and one more."""
    one = ring(170, WOOD, 0.2) + decay(band(noise(0.2), 90, 1300), 0.05)
    return room(band(mix(1.3, (0, one, 1), (0.24, one, 0.85), (0.72, one, 1)), high=2200), 0.9, 0.4, 2600)


def jazz_bar_steps():
    """Somebody heavy takes a few steps, stands, and takes a few more."""
    out = silence(3.0)
    for i, at in enumerate((0.05, 0.6, 1.17, 1.8, 2.45)):
        out += mix(3.0, (at, decay(band(noise(0.2), 60, 480), 0.09), 1.0 - 0.1 * i), (at + 0.09, decay(band(noise(0.08), 400, 2400), 0.03), 0.22), (at + 0.03, shape(sine(slide(310, 250, 0.16), 0.16) * band(noise(0.16), high=90) * 3, 0.03, 0.06), 0.1 if i % 2 else 0.02))
    return room(out, 0.6, 0.3, 2000)


def jazz_bar_dice():
    """Five dice in a leather cup, and then on wood."""
    out = silence(1.7)
    for at in np.sort(dice.uniform(0.02, 0.8, 34)):
        out += mix(1.7, (at, band(ring(dice.uniform(900, 1700), WOOD, 0.06), high=2600) + decay(band(noise(0.06), 300, 2200), 0.015), dice.uniform(0.3, 0.8)))
    for i in range(5):
        at = 0.95 + dice.uniform(0, 0.06)
        for k in range(4):
            out += mix(1.7, (at, ring(dice.uniform(1900, 2900), WOOD, 0.06) + decay(band(noise(0.06), 1200, 7000), 0.012), 0.9 * 0.62 ** k))
            at += 0.13 * 0.7 ** k
    return room(out, 0.2, 0.08)


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if callable(made) and name.startswith("jazz_bar_")]:
        if name in wanted or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name]())
            print("made", name)


if __name__ == "__main__":
    main()
