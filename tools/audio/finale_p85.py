#!/usr/bin/env python3
"""Makes the sounds of the orchard on 85: art/sounds/finale_p85_*.ogg and loop_finale_p85_rise.ogg

  python3 tools/audio/finale_p85.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def rise():
    """Water that goes up: every drop's note climbs, and swells before it is struck."""
    s = 14
    out = 0.16 * band(noise(s), 900, 5200) * slow(s, 0.5, 1, 30) + 0.22 * band(noise(s), 260, 900) * slow(s, 0.4, 1, 22)
    notes = np.array([1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2]) * 740
    for _ in range(1100):
        n = dice.uniform(0.03, 0.11)
        p = dice.uniform(900, 3400)
        x = sine(slide(p, p * dice.uniform(1.3, 1.9), n), n) * np.linspace(0, 1, int(n * RATE)) ** 2.5
        i = dice.integers(0, len(out) - len(x))
        out[i:i + len(x)] += x * dice.uniform(0.05, 1) ** 2 * 0.35
    for _ in range(46): # Now and then one rings like glass.
        n = dice.uniform(0.7, 1.6)
        p = dice.choice(notes) * dice.choice([1, 2])
        x = sine(p, n) * np.sin(np.linspace(0, np.pi, int(n * RATE))) ** 3
        i = dice.integers(0, len(out) - len(x))
        out[i:i + len(x)] += x * dice.uniform(0.01, 0.06)
    return seamless(out, 2)


def creak(seconds, pitch):
    """Wood under a slow load: small slips, unevenly spaced."""
    out = silence(seconds + 0.2)
    t = 0.0
    while t < seconds:
        n = 0.05
        x = ring(pitch * dice.uniform(0.94, 1.08), [(1, 1, 0.03), (2.3, 0.6, 0.02), (3.9, 0.4, 0.012)], n)[: int(n * RATE)]
        i = int(t * RATE)
        out[i:i + len(x)] += x[: len(out) - i] * dice.uniform(0.3, 1) * np.sin(np.pi * t / seconds) ** 0.6
        t += dice.uniform(0.012, 0.05)
    return out


def grow():
    s = 23.0
    t = times(s)
    up = np.interp(t, [0, 2, 9, 15, 19, 23], [0.05, 0.25, 0.9, 1, 0.45, 0])
    earth = band(noise(s), 28, 130) * slow(s, 0.3, 1, 60) * np.interp(t, [0, 1, 6, 12, 18], [0.3, 0.8, 1.6, 0.7, 0]) * 1.8
    crumbs = band(noise(s), 500, 3800) * slow(s, 0, 1, 420) ** 5 * np.interp(t, [0, 1, 7, 13], [0.4, 0.9, 0.7, 0]) * 1.1
    leaves = band(noise(s), 2200, 9000) * slow(s, 0.2, 1, 110) ** 2 * np.interp(t, [0, 5, 12, 17, 23], [0, 0.1, 1, 0.8, 0]) * 0.55
    parts = [(0, earth, 1), (0, crumbs, 0.8), (0, leaves, 0.8)]
    for _ in range(26):
        at = dice.triangular(0.5, 7, 17)
        parts.append((at, creak(dice.uniform(0.5, 1.8), dice.uniform(110, 420) * (1.5 - at / 22)), dice.uniform(0.15, 0.5)))
    # A chord that opens with the crown.
    for i, p in enumerate([98, 147, 196, 246.9, 293.7, 392, 493.9, 587.3]):
        voice = sum(sine(p * k * (1 + 0.0015 * j), s, i + j) / k ** 1.8 for k in (1, 2, 3) for j in (-1, 1))
        parts.append((0, voice * np.interp(t, [0, 1 + i * 1.5, 6 + i * 1.6, 19, 23], [0, 0, 1, 0.8, 0]) * (1 + 0.15 * np.sin(t * (2.1 + i * 0.3))), 0.055))
    return room(mix(s, *parts) * (0.35 + 0.65 * up), 2.6, 0.35, 5000)


def bough():
    return room(mix(2.4, (0, creak(1.7, 240), 0.35), (0.1, band(noise(2.1), 1800, 8000) * slow(2.1, 0, 1, 26) ** 2 * np.sin(np.linspace(0, np.pi, int(2.1 * RATE))), 0.7)), 0.9, 0.2)


SOUNDS = dict(loop_rise=rise, grow=grow, bough=bough)
for name, make in SOUNDS.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    loops = name.startswith("loop_")
    save(("loop_finale_p85_" + name[5:]) if loops else "finale_p85_" + name, make(), 0.5 if loops else 0.75, 2)
