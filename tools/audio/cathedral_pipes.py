#!/usr/bin/env python3
"""Makes the sounds of the organ's works: blower, bellows, pipes blown by hand, the workshop.

  python3 tools/audio/cathedral_pipes.py [NAME...]
"""
import sys

import numpy as np

from synth import *

P = "cathedral_pipes_"


def harmonics(f, seconds, levels, detune=0.0):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * f * k * (1 + detune * k) * t + k * 1.7) * w for k, w in enumerate(levels, 1) if w and f * k < 16000)


PRINCIPAL = [1, 0.62, 0.36, 0.2, 0.12, 0.07, 0.045, 0.03]
FLUTE = [1, 0.12, 0.1, 0.02, 0.015]
STRING = [0.5, 0.7, 0.62, 0.55, 0.42, 0.32, 0.24, 0.18, 0.12, 0.09]
WOOD_PIPE = [1, 0.03, 0.3, 0.02, 0.1, 0.0, 0.03]
REED = [0.6, 0.75, 0.9, 0.8, 0.72, 0.6, 0.5, 0.4, 0.33, 0.27, 0.2, 0.16, 0.12, 0.09]


def spoken(f, levels, seconds, breath=0.05, chiff=0.35, start=0.05):
    """A pipe blown for a moment: it coughs, speaks and stops."""
    x = harmonics(f, seconds, levels) * (1 + 0.012 * np.sin(2 * np.pi * 5.1 * times(seconds)))
    x = shape(x / np.max(np.abs(x)), start, 0.09)
    air = band(noise(seconds), f * 1.5, 7000)
    cough = decay(band(noise(seconds), f * 1.8, f * 6 + 800), 0.09) + decay(sine(f * 2.98, seconds), 0.07) * 0.6
    return room(x + shape(air, 0.02, 0.06) * breath + cough * chiff, 1.6, 0.35)


def blow_principal(): return spoken(440, PRINCIPAL, 1.5)
def blow_flute(): return spoken(440, FLUTE, 1.5, 0.1, 0.45, 0.07)
def blow_string(): return spoken(440, STRING, 1.5, 0.05, 0.5, 0.12)
def blow_wood(): return spoken(220, WOOD_PIPE, 1.7, 0.09, 0.4, 0.08)
def blow_reed(): return spoken(220, REED, 1.4, 0.02, 0.1, 0.02)
def blow_deep(): return spoken(55, [1, 0.5, 0.35, 0.2, 0.16, 0.1, 0.08], 2.6, 0.12, 0.5, 0.25)


def steady(levels, f=440, seconds=2.0, breath=0.012):
    """Whole periods, so it repeats without a seam and beats cleanly against another."""
    x = harmonics(f, seconds + 0.5, levels)
    return x[: int(seconds * RATE)] / np.max(np.abs(x)) + seamless(band(noise(seconds + 0.5), 900, 6000), 0.5) * breath


def blower():
    n = 6.0
    t = times(n + 1)
    hum = harmonics(60, n + 1, [0.5, 1, 0.2, 0.5, 0.1, 0.25]) * 0.22
    whir = sum(np.sin(2 * np.pi * f * t + 0.8 * np.sin(2 * np.pi * 0.5 * t)) * w for f, w in ((232, 0.13), (464, 0.05), (29, 0.3)))
    air = band(noise(n + 1), 90, 900) * 0.8 * (1 + 0.1 * np.sin(2 * np.pi * 29 * t)) + band(noise(n + 1), 1200, 4000) * 0.1
    return seamless(hum + whir + air * 0.55, 1.0)


def run(up):
    n = 3.6
    curve = slide(0.03, 1, n, 0.55) if up else slide(1, 0.0, n, 0.6)
    hum = sine(120 * curve + 4, n) * 0.5 + sine(240 * curve + 4, n) * 0.25 + sine(58 * curve, n) * 0.5
    air = band(noise(n), 90, 900) * curve ** 1.5
    x = (hum * 0.4 + air * 0.8) * (0.15 + 0.85 * curve)
    return shape(mix(n, (0, x, 1), (0.02, decay(band(noise(0.3), 300, 3000), 0.08), 0.6)), 0.01, 0.4)


def switch(): return room(mix(0.4, (0, ring(720, METAL, 0.4), 0.4), (0.0, decay(band(noise(0.2), 400, 5000), 0.05), 1), (0.05, ring(240, WOOD, 0.3), 0.8)), 0.5, 0.2)


def creak(seconds, low, high, rate):
    """Wood and leather under load: a slow train of clicks through a few resonances."""
    out = silence(seconds)
    t = 0.0
    while t < seconds - 0.03:
        grain = ring(dice.uniform(low, high), WOOD, 0.06)
        i = int(t * RATE)
        out[i:i + len(grain)] += grain[: len(out) - i] * dice.uniform(0.3, 1)
        t += dice.uniform(0.6, 1.5) / rate
    return out


def bellows():
    air = shape(band(noise(1.3), 150, 1400), 0.35, 0.5)
    return room(mix(1.4, (0, air, 0.6), (0, creak(0.9, 180, 420, 34), 0.35), (1.05, ring(120, WOOD, 0.3), 1.0)), 0.7, 0.25)


def bellows_rise():
    return room(mix(1.1, (0, shape(band(noise(1.0), 300, 2600), 0.2, 0.5), 0.5), (0.1, creak(0.7, 240, 560, 26), 0.3)), 0.6, 0.2)


def shutters():
    return room(mix(0.9, (0, creak(0.45, 300, 800, 60), 0.3), *[(0.1 + 0.05 * i + dice.uniform(0, 0.02), ring(dice.uniform(170, 260), WOOD, 0.25), 0.5) for i in range(9)]), 1.6, 0.35)


def tracker(): return room(mix(0.2, (0, ring(900, WOOD, 0.15), 0.6), (0.03, ring(420, WOOD, 0.15), 0.8), (0, decay(band(noise(0.1), 1500, 6000), 0.03), 0.3)), 0.4, 0.15)
def plane():
    x = band(noise(0.8), 1100, 7500) * (0.7 + 0.3 * np.sin(2 * np.pi * 46 * times(0.8))) + band(noise(0.8), 250, 700) * 0.6
    return room(shape(x, 0.09, 0.2), 0.4, 0.12)


def pour():
    bubbles = mix(2.2, *[(dice.uniform(0, 1.9), decay(sine(slide(f, f * 1.7, 0.09), 0.09), 0.06), dice.uniform(0.2, 0.7)) for f in dice.uniform(180, 700, 60)])
    return room(shape(bubbles + band(noise(2.2), 2500, 9000) * 0.16 + band(noise(2.2), 100, 500) * 0.3, 0.1, 0.5), 0.5, 0.15)


def cast(): return seamless(band(noise(3), 180, 1100) * 0.7 + band(noise(3), 3000, 8000) * 0.12 + creak(3, 140, 300, 9) * 0.3, 0.8)


def fire():
    pops = mix(6, *[(dice.uniform(0, 5.9), decay(band(noise(0.05), 800, 6000), 0.02), dice.uniform(0.1, 0.8)) for _ in range(46)])
    return seamless(band(noise(6), 60, 420) * 0.5 + pops * 0.8, 1.0)


def cut(): return room(mix(0.35, (0, shape(band(noise(0.22), 2200, 9000), 0.05, 0.08), 0.7), (0.2, ring(1900, METAL, 0.15), 0.25)), 0.3, 0.1)
def nick(): return room(mix(0.2, (0, decay(band(noise(0.1), 3000, 9000), 0.04), 0.7), (0, ring(2600, METAL, 0.12), 0.3)), 0.3, 0.1)
def tap(): return room(mix(0.3, (0, ring(1480, METAL, 0.3), 0.6), (0, decay(band(noise(0.1), 800, 5000), 0.02), 0.6)), 0.8, 0.25)
def slab(): return room(mix(0.8, (0, shape(band(noise(0.5), 300, 2500), 0.1, 0.2), 0.4), (0.35, ring(150, METAL, 0.45), 0.9), (0.35, ring(95, WOOD, 0.3), 1)), 0.6, 0.2)


SOUNDS = {"blow_principal": blow_principal, "blow_flute": blow_flute, "blow_string": blow_string, "blow_wood": blow_wood, "blow_reed": blow_reed, "blow_deep": blow_deep,
          "loop:principal": lambda: steady(PRINCIPAL), "loop:blower": blower, "loop:cast": cast, "loop:fire": fire, "start": lambda: run(True), "stop": lambda: run(False), "switch": switch,
          "bellows": bellows, "bellows_rise": bellows_rise, "shutters": shutters, "tracker": tracker, "plane": plane, "pour": pour, "cut": cut, "nick": nick, "tap": tap, "slab": slab}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        if len(sys.argv) < 2 or name.split(":")[-1] in sys.argv[1:]:
            loops = name.startswith("loop:")
            save(("loop_" if loops else "") + P + name.split(":")[-1], make(), 0.6)
            print(name)
