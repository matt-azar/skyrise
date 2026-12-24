#!/usr/bin/env python3
"""Makes the sounds of the penthouse's observatory and model room."""
import numpy as np
from synth import *


def clicks(seconds, each, pitch, fade=0.02, uneven=0.0, loud=1.0):
    strip = []
    count = int(seconds / each)
    for i in range(count):
        tick = ring(pitch * dice.uniform(0.96, 1.04), METAL, 0.09) * 0.5 + decay(band(noise(0.09), 1500, 7000), fade)
        strip.append((i * each + dice.uniform(0, uneven), tick, loud * dice.uniform(0.7, 1.0)))
    return mix(seconds, *strip)


def loop_penthouse_gears():
    """Brass teeth and oil, slowly."""
    teeth = clicks(2.4, 0.08, 1900, 0.008, 0.008, 0.5)
    hum = band(noise(3.0), 140, 520) * 0.5
    return teeth + seamless(hum, 0.6)[: len(teeth)]


def loop_penthouse_orrery():
    """A ratchet over a train of small wheels."""
    ratchet = clicks(2.0, 0.125, 1250, 0.012, 0.0, 0.9)
    wheels = clicks(2.0, 0.05, 2900, 0.006, 0.01, 0.25)
    return ratchet + wheels + seamless(band(noise(2.5), 200, 700) * 0.25, 0.5)[: len(ratchet)]


def loop_penthouse_projector():
    """A small old motor and its fan."""
    t = times(4)
    motor = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 1), (120, .5), (240, .12), (31, .3)))
    return motor * 0.4 + seamless(band(noise(5), 200, 1500), 1.0) * 0.5 * (1 + 0.1 * np.sin(2 * np.pi * 7 * t))


def penthouse_tally():
    return mix(0.14, (0, ring(2300, METAL, 0.1), 0.6), (0, decay(band(noise(0.05), 1000, 6000), 0.01), 1), (0.045, ring(1700, METAL, 0.08), 0.4))


def penthouse_pencil():
    """A tick and a few words in soft pencil."""
    strokes = [(0.0, 0.09), (0.12, 0.2), (0.4, 0.13), (0.57, 0.16), (0.78, 0.1), (0.92, 0.24)]
    return mix(1.3, *[(at, shape(band(noise(n), 1800, 6500) * (0.6 + 0.4 * sine(dice.uniform(18, 34), n)), 0.02, 0.05), dice.uniform(0.6, 1)) for at, n in strokes])


def penthouse_dial():
    return mix(0.25, (0, ring(980, METAL, 0.2), 0.7), (0, decay(band(noise(0.05), 800, 5000), 0.012), 0.9))


def penthouse_chalk():
    parts = []
    for at, n in ((0.0, 0.22), (0.3, 0.3)):
        squeak = sine(slide(2100, 1800, n), n) * 0.12
        parts.append((at, shape(band(noise(n), 900, 5000) + squeak, 0.01, 0.06), 1.0))
    return mix(0.7, (0, decay(band(noise(0.04), 600, 3000), 0.015), 1.2), *parts)


def penthouse_mini_tap():
    """Something the size of a chess piece, set down."""
    return room(mix(0.2, (0, ring(620, WOOD, 0.15), 1), (0, ring(2700, METAL, 0.1), 0.2)), 0.4, 0.15)


def penthouse_mini_clock():
    """A key, then a few seconds of running, then nothing."""
    parts = [(i * 0.09, ring(1500, METAL, 0.08) * 0.5 + decay(band(noise(0.08), 1000, 5000), 0.01), 0.8) for i in range(7)]
    parts += [(0.9 + i * 0.25, ring(1100 if i % 2 else 1300, WOOD, 0.1), 0.6 if i < 14 else 0.35) for i in range(16)]
    return room(mix(5.0, *parts), 0.4, 0.12)


LOUD = {"loop_penthouse_gears": 0.5, "loop_penthouse_projector": 0.35, "loop_penthouse_orrery": 0.6}

if __name__ == "__main__":
    for name, made in list(globals().items()):
        if name.startswith(("penthouse_", "loop_penthouse_")):
            save(name, made(), LOUD.get(name, 0.7), 1)
            print("made", name)
