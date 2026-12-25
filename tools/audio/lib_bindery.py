#!/usr/bin/env python3
"""Makes the sounds of the bindery: tools/audio/lib_bindery.py"""
import numpy as np
from synth import METAL, WOOD, band, decay, dice, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times


def out(name, x, peak=0.6):
    save("lib_bindery_" + name, room(x, 0.5, 0.12), peak)


def tick(pitch, seconds=0.06, loud=1.0):
    return (ring(pitch, METAL, seconds + 0.1) * 0.4 + np.pad(decay(band(noise(seconds), 2500, 9000), 0.012), (0, int(0.1 * 44100)))[: int((seconds + 0.1) * 44100)] * 0.6) * loud


def thud(pitch, seconds=0.3):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.4), seconds), seconds * 0.7) + decay(band(noise(seconds), 80, 700), 0.05) * 0.7


def creak(low, high, seconds, rate=38):
    """Wood or iron sticking and slipping under a load."""
    x, t = silence(seconds), 0.0
    while t < seconds - 0.05:
        p = low + (high - low) * t / seconds
        x += mix(seconds, (t, decay(sine(p * dice.uniform(0.96, 1.04), 0.05), 0.02), dice.uniform(0.4, 1)))
        t += dice.uniform(0.6, 1.4) / rate
    return shape(x, 0.03, 0.1)


for i, pitch in enumerate((2300, 2650, 2050)):
    out(f"sort_{i}", tick(pitch), 0.45)
out("knock", mix(0.5, (0, ring(420, WOOD, 0.3), 1), (0, thud(150, 0.2), 0.8)))
sticky = band(noise(0.7), 900, 5200) * (0.35 + 0.65 * np.abs(np.sin(times(0.7) * 31)) ** 3)
out("roll", shape(sticky, 0.08, 0.2) + shape(band(noise(0.7), 60, 240), 0.1, 0.2) * 1.2, 0.4)
rumble = band(noise(0.9), 50, 420) * (0.6 + 0.4 * np.sign(np.sin(times(0.9) * 2 * np.pi * 9)))
out("bed", shape(rumble, 0.05, 0.12) + creak(320, 380, 0.9, 20) * 0.15, 0.55)
out("bar", mix(1.1, (0, creak(180, 250, 0.6, 46), 0.7), (0.52, thud(62, 0.5), 1.2), (0.54, ring(310, METAL, 0.5), 0.12)), 0.75)
out("back", mix(0.6, (0, ring(520, METAL, 0.4), 0.3), (0.05, thud(110, 0.25), 0.7)), 0.5)
out("lid", mix(0.6, (0, creak(500, 640, 0.25, 30), 0.3), (0.24, ring(380, WOOD, 0.2), 0.8), (0.25, tick(1500), 0.5)), 0.5)
paper = band(noise(0.5), 1400, 9000) * np.interp(times(0.5), (0, 0.06, 0.16, 0.24, 0.5), (0, 1, 0.3, 0.7, 0))
out("sheet", paper * (0.6 + 0.4 * np.abs(sine(23, 0.5))), 0.4)
out("crease", shape(band(noise(0.45), 2600, 8000), 0.05, 0.12) * np.linspace(0.5, 1, int(0.45 * 44100)), 0.35)
out("needle", mix(0.45, (0, decay(band(noise(0.05), 700, 3000), 0.02), 1), (0.06, shape(band(noise(0.33), 1800, 6000), 0.05, 0.2), 0.25)), 0.4)
out("brush", shape(band(noise(0.4), 500, 3200), 0.1, 0.2) * (0.7 + 0.3 * sine(17, 0.4)), 0.35)
out("screw", creak(240, 300, 0.55, 26) + shape(band(noise(0.55), 100, 600), 0.1, 0.2) * 0.3, 0.45)
out("chop", mix(0.7, (0, shape(band(noise(0.16), 1500, 7000), 0.02, 0.05), 0.6), (0.14, thud(90, 0.3), 1.1), (0.14, ring(900, METAL, 0.4), 0.2)), 0.7)
hiss = band(noise(0.8), 3500, 11000) * np.exp(-times(0.8) * 5)
out("stamp", mix(1.0, (0, thud(130, 0.15), 0.6), (0.03, hiss, 0.55)), 0.45)
out("rub", shape(band(noise(0.3), 1500, 5500), 0.08, 0.12), 0.3)
out("drop", mix(0.3, (0, decay(sine(slide(520, 1150, 0.12, 0.6), 0.12), 0.05), 1)), 0.35)
swish = band(noise(1.0), 300, 1500) * np.interp(times(1.0), (0, 0.25, 0.7, 1.0), (0, 1, 0.7, 0))
out("comb", swish + band(noise(1.0), 2000, 5000) * 0.05, 0.3)
out("lever", mix(0.8, (0, creak(420, 520, 0.2, 30), 0.3), (0.16, ring(660, METAL, 0.4), 0.35), (0.3, thud(95, 0.25), 0.9), (0.5, tick(1300), 0.4)), 0.6)
out("peg", tick(900, 0.05) * 0.5 + np.pad(ring(700, WOOD, 0.1), (0, 0))[: int(0.15 * 44100)].sum() * 0, 0.4)
out("latch", mix(0.5, (0, ring(480, METAL, 0.3), 0.6), (0.1, ring(430, METAL, 0.3), 0.5), (0.1, thud(140, 0.15), 0.5)), 0.5)
out("drawer", mix(0.7, (0, shape(band(noise(0.4), 120, 900), 0.08, 0.15), 0.7), (0.1, tick(2400), 0.25), (0.2, tick(2100), 0.2), (0.38, thud(130, 0.2), 0.7)), 0.5)
fire = band(noise(9.0), 60, 500) * (0.7 + 0.3 * band(noise(9.0), None, 2) / 0.02)
for _ in range(60):
    at = dice.uniform(0, 8.8)
    fire = fire + mix(9.0, (at, decay(band(noise(0.04), 1200, 7000), 0.01), dice.uniform(0.4, 2.0)))
save("loop_lib_bindery_stove", seamless(fire, 1.0), 0.4)
