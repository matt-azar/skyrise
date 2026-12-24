#!/usr/bin/env python3
"""Makes the Reading Room's own sounds: python3 tools/audio/lib_hall.py"""
import numpy as np
from synth import RATE, band, decay, dice, mix, noise, ring, room, save, seamless, shape, sine, slide, times, METAL, WOOD


def thud():
    x = mix(0.6, (0, decay(sine(slide(115, 58, 0.4, 0.5), 0.4), 0.16), 1.0), (0, decay(band(noise(0.2), 120, 1500), 0.05), 0.9), (0.07, decay(band(noise(0.2), 200, 1800), 0.04), 0.4))
    save("lib_hall_thud", room(x, 1.8, 0.4, 2500), 0.7)


def tick():
    x = mix(0.4, (0, ring(410, WOOD, 0.3), 0.9), (0, ring(1650, METAL, 0.2, 0.01), 0.18), (0.03, decay(band(noise(0.05), 900, 3500), 0.012), 0.5))
    save("lib_hall_clock_tick", room(x, 1.5, 0.3, 3000), 0.6)


def wind():
    parts = []
    t = 0.05
    for turn in range(3):
        for k in range(11): # The pawl over the ratchet
            parts.append((t, ring(980 + dice.uniform(-30, 30), METAL, 0.12, 0.02), 0.5 + 0.2 * np.sin(k / 11 * np.pi)))
            parts.append((t, decay(band(noise(0.05), 400, 2600), 0.014), 0.7))
            t += 0.047 + 0.012 * np.cos(k / 11 * 2 * np.pi)
        t += 0.09
    parts.append((t, ring(190, WOOD, 0.3), 0.8))
    save("lib_hall_clock_wind", room(mix(t + 0.6, *parts), 1.6, 0.3, 4000), 0.65)


def clap():
    x = np.zeros(int(0.2 * RATE))
    for at, loud in ((0, 1), (0.004, 0.7), (0.009, 0.5)):
        y = decay(band(noise(0.12), 700, 3200), 0.018, 0.0005)
        i = int(at * RATE)
        x[i:i + len(y)] += y[:len(x) - i] * loud
    save("lib_hall_clap", room(x, 2.4, 0.3, 4000), 0.75)


def radiator():
    x = mix(0.8, (0, band(noise(0.35), 500, 3200) * np.interp(times(0.35), [0, 0.1, 0.35], [0, 0.4, 0]), 0.6), (0.12, ring(1500, METAL, 0.2, 0.02), 0.25), (0.3, ring(1380, METAL, 0.3, 0.02), 0.35))
    save("lib_hall_valve", x, 0.5)
    pipe = [(1, 1, 0.5), (2.76, 0.5, 0.3), (5.4, 0.3, 0.15)]
    parts = [(t, ring(p, pipe, 0.8) + decay(band(noise(0.8), 200, 1500), 0.03), l) for t, p, l in ((0, 310, 1), (0.42, 305, 0.7), (0.6, 312, 0.85), (1.5, 268, 0.35), (1.9, 266, 0.25))]
    save("lib_hall_knock", room(mix(3.0, *parts), 1.5, 0.35, 2500), 0.7)
    s = 6.0
    hiss = band(noise(s), 2500, 9000) * (0.6 + 0.2 * np.sin(2 * np.pi * times(s) / 2.3)) + band(noise(s), 200, 700) * 0.15
    save("loop_lib_hall_radiator", seamless(hiss, 1.0), 0.4)


for make in (thud, tick, wind, clap, radiator):
    make()
