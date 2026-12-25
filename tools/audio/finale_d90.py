#!/usr/bin/env python3
"""Makes the sounds of the Sun: the flame, the great clock and its bells. art/sounds/d90_*.ogg

  python3 tools/audio/finale_d90.py [NAME...]

Everything with a pitch belongs to D major, so whatever sounds together agrees.
"""
import sys

from synth import *

CHIME = [(0.5, 0.35, 5.0), (1, 1, 4.2), (1.2, 0.35, 2.6), (1.5, 0.35, 2.4), (2, 0.55, 2.0), (2.67, 0.25, 1.2), (3.01, 0.2, 0.9), (4.2, 0.12, 0.5), (5.4, 0.07, 0.3)]


def puff(seconds, low, high):
    """A flame that catches."""
    t = times(seconds)
    flutter = 0.7 + 0.3 * np.sin(2 * np.pi * 17 * t + 3 * np.sin(2 * np.pi * 5 * t))
    return band(noise(seconds), low, high) * np.minimum(t / 0.05, 1) * np.exp(-t * 5 / seconds) * flutter


def glass(note, seconds):
    return ring(hertz(note), [(1, 1, seconds), (2.0, 0.35, seconds * 0.6), (3.0, 0.2, seconds * 0.4), (5.4, 0.08, seconds * 0.15)], seconds, 0.001)


def chord(notes, seconds=9.0):
    x = silence(seconds)
    for k, note in enumerate(notes):
        x += mix(seconds, (0.012 * k, ring(hertz(note), CHIME, seconds - 0.1, 0.0012), 1.0 / (1 + 0.35 * k)))
    x += mix(seconds, (0, decay(band(noise(0.1), 700, 5000), 0.04), 0.5))
    return room(x, 4.0, 0.5, 3200)


def tick(pitch, bright=1.0):
    return ring(pitch, METAL, 0.3, 0.01) * 0.5 + mix(0.3, (0, decay(band(noise(0.05), 900, 6000), 0.018), 0.8 * bright), (0, decay(sine(slide(170, 90, 0.2, 0.4), 0.2), 0.12), 0.8))


def light(): return room(mix(2.6, (0, puff(1.6, 180, 1900), 1.6), (0.1, glass(74, 2.2), 0.35), (0.18, glass(81, 2.0), 0.2)), 2.4, 0.4)
def catch(): return room(mix(1.8, (0, glass(74, 1.6), 0.6), (0.02, glass(86, 1.2), 0.18), (0, puff(0.6, 300, 2600), 0.7)), 2.4, 0.45)
def take(): return room(mix(0.7, (0, puff(0.6, 200, 1500), 1.0), (0.05, ring(1174, METAL, 0.4), 0.12)), 1.4, 0.3)
def tooth(): return room(mix(0.9, (0, tick(196), 1.0), (0.07, tick(147, 0.5), 0.7)), 2.6, 0.4, 2400)
def bell(): return chord([62, 74], 9.0)


def ratchet():
    x, at = silence(1.5), 0.0
    for k in range(11):
        x += mix(1.5, (at, tick(dice.uniform(620, 700), 0.6), 0.9 - 0.06 * k))
        at += 0.05 + 0.009 * k
    return room(x, 1.4, 0.25)


def drop():
    plip = decay(sine(slide(420, 1150, 0.09, 0.6), 0.09), 0.07, 0.002)
    return room(mix(1.6, (0, plip, 1.0), (0.13, decay(sine(slide(700, 1500, 0.06, 0.6), 0.06), 0.05), 0.3), (0, glass(81, 1.4), 0.12)), 2.0, 0.4)


def loop_clock():
    """One second to a beat, the great wheels under it and a smaller train between."""
    long = 17
    x = silence(long)
    for k in range(long):
        x += mix(long, (k, tick(147 if k % 2 else 165, 0.5), 0.8), (k + 0.5, tick(440, 0.4), 0.16), (k + 0.25, tick(660, 0.4), 0.07), (k + 0.75, tick(620, 0.4), 0.07))
    t = times(long)
    x += band(noise(long), 50, 180) * (0.6 + 0.4 * np.sin(2 * np.pi * t)) * 0.22
    x += sum(np.sin(2 * np.pi * p * t) * a for p, a in ((73, 0.05), (110, 0.03), (147, 0.02)))
    return echo_loop(x[:16 * RATE], 2.6, 0.45, 2200)


if __name__ == "__main__":
    made = {"light": light, "catch": catch, "take": take, "tooth": tooth, "bell": bell, "ratchet": ratchet, "drop": drop, "loop_clock": loop_clock,
            **{f"strike_{i + 1}": (lambda notes=notes: chord(notes)) for i, notes in enumerate(((50, 62, 69, 78), (57, 64, 69, 73), (55, 62, 67, 71), (50, 57, 66, 74)))}}
    for name in sys.argv[1:] or made:
        save("loop_d90_clock" if name == "loop_clock" else "d90_" + name, made[name]())
