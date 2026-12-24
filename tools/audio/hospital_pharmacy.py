#!/usr/bin/env python3
"""Makes the sounds of the hospital's pharmacy. Name some to make only those again.

  tools/audio/hospital_pharmacy.py [hospital_pharmacy_note ...]
"""
import sys

from synth import *

CLEAR = [(1, 1, 1.1), (2.76, 0.32, 0.5), (5.4, 0.14, 0.22), (8.9, 0.05, 0.1)]
SMALL = [(1, 1, 0.12), (2.6, 0.5, 0.07), (4.9, 0.3, 0.04)]
OAKEN = [(1, 1, 0.07), (1.9, 0.6, 0.05), (3.3, 0.3, 0.03)]


def tone(note, seconds=2.2): # A glass with a wet finger let go of it
    return ring(hertz(note), CLEAR, seconds) * 0.8 + shape(sine(hertz(note), seconds), 0.03, 1.4) * 0.16


def grains(seconds, low, high, count, loud=1.0):
    out = silence(seconds)
    for _ in range(count):
        at, s = dice.uniform(0, seconds * 0.85), dice.uniform(0.004, 0.02)
        out = mix(seconds, (0, out, 1), (at, decay(band(noise(s + 0.01), low, high), s), dice.uniform(0.2, 1) * loud))
    return out


def thud(pitch, seconds=0.2, grit=0.4):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.3), seconds), seconds * 0.7) + decay(band(noise(seconds), 90, pitch * 9), seconds * 0.35) * grit


def hospital_pharmacy_note(): return room(tone(72), 0.9, 0.22)
def hospital_pharmacy_chord(): return room(mix(3.4, *[(i * 0.075, tone(n, 2.6), 0.8 - i * 0.07) for i, n in enumerate((60, 67, 72, 76, 79))]), 1.4, 0.3)
def hospital_pharmacy_finale():
    tune = [60, 64, 67, 72, 76, 79, 84, 79, 84, 88]
    return room(mix(6.5, *[(i * 0.17, tone(n, 3.0), 0.55) for i, n in enumerate(tune)], *[(1.9 + i * 0.03, tone(n, 4.2), 0.5) for i, n in enumerate((48, 60, 67, 76, 84, 91))]), 2.0, 0.35)
def hospital_pharmacy_set(): return mix(0.4, (0, ring(2350, SMALL, 0.3), 0.7), (0.0, thud(210, 0.12, 0.3), 0.6), (0.045, ring(2600, SMALL, 0.2), 0.25))
def hospital_pharmacy_tray(): return mix(0.9, *[(dice.uniform(0, 0.42), ring(dice.uniform(1900, 3400), SMALL, 0.25), dice.uniform(0.25, 0.7)) for _ in range(9)], (0, grains(0.5, 900, 5000, 60, 0.4), 0.6))
def hospital_pharmacy_sign(): return mix(0.8, *[(i * 0.11, shape(band(noise(0.1), 2200, 6500), 0.02, 0.04), 0.5 + 0.3 * (i % 2)) for i in range(6)])
def hospital_pharmacy_step(): return mix(0.3, (0, ring(190, OAKEN, 0.25), 0.9), (0, thud(95, 0.2, 0.5), 0.8))
def hospital_pharmacy_drawer_open(): return mix(0.6, (0, shape(band(noise(0.36), 250, 1900) * slide(0.35, 1.0, 0.36), 0.03, 0.08), 0.5), (0.33, ring(260, OAKEN, 0.2), 0.8), (0.34, ring(3100, SMALL, 0.12), 0.12))
def hospital_pharmacy_drawer_shut(): return mix(0.5, (0, shape(band(noise(0.24), 250, 1700) * slide(0.4, 1.0, 0.24), 0.02, 0.03), 0.45), (0.23, thud(130, 0.2, 0.5), 0.9), (0.235, ring(240, OAKEN, 0.2), 0.6))
def hospital_pharmacy_scoop(): return mix(0.8, (0, grains(0.7, 1200, 7000, 170, 0.8), 0.9), (0.05, ring(1500, SMALL, 0.2), 0.2))
def hospital_pharmacy_cup():
    f = 620 + 260 * np.linspace(0, 1, int(0.75 * RATE)) + 90 * np.sin(2 * np.pi * 13 * times(0.75))
    return mix(1.0, (0, shape(sine(f, 0.75) * (0.5 + 0.5 * np.sin(2 * np.pi * 17 * times(0.75))), 0.05, 0.15), 0.35), (0, shape(band(noise(0.75), 700, 3600), 0.05, 0.2), 0.5), (0.8, ring(2100, SMALL, 0.2), 0.2))
def hospital_pharmacy_drop(): return mix(0.6, (0, decay(sine(slide(520, 1350, 0.09, 0.6), 0.09), 0.07), 0.9), (0.13, decay(sine(slide(700, 1500, 0.07, 0.6), 0.07), 0.05), 0.4))
def hospital_pharmacy_card(): return mix(0.25, (0, decay(band(noise(0.1), 1800, 7500), 0.05, 0.012), 0.8), (0.07, decay(band(noise(0.08), 900, 4200), 0.03), 0.7))
def hospital_pharmacy_weight(): return mix(0.6, (0, ring(2900, METAL, 0.5), 0.6), (0, thud(240, 0.1, 0.4), 0.4))
def hospital_pharmacy_tick(): return ring(3800, SMALL, 0.12)
def hospital_pharmacy_press(): return mix(0.7, (0, shape(band(noise(0.16), 300, 1600), 0.05, 0.03), 0.4), (0.16, thud(105, 0.22, 0.7), 1), (0.165, ring(840, METAL, 0.35), 0.25), (0.4, shape(band(noise(0.18), 300, 1300), 0.05, 0.08), 0.25))
def hospital_pharmacy_spread(): return shape(band(noise(0.26), 500, 2600) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * times(0.26))), 0.06, 0.12)
def hospital_pharmacy_cork(): return mix(0.35, (0, shape(sine(slide(330, 240, 0.09), 0.09) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 70 * times(0.09)))), 0.01, 0.03), 0.35), (0.09, thud(300, 0.12, 0.5), 1))
def hospital_pharmacy_stick(): return mix(0.3, (0, decay(band(noise(0.1), 500, 3500), 0.04), 0.9), (0.03, thud(170, 0.12, 0.3), 0.7))
def hospital_pharmacy_bronze(): return room(mix(3.2, (0, ring(294, [(1, 1, 2.2), (2.0, 0.6, 1.4), (2.41, 0.5, 1.0), (3.0, 0.35, 0.8), (4.5, 0.25, 0.4), (6.7, 0.12, 0.2)], 3.0), 1), (0, thud(150, 0.12, 0.6), 0.4)), 1.0, 0.22)
def loop_hospital_pharmacy_grind():
    t = times(3.0)
    turning = 0.55 + 0.45 * np.sin(2 * np.pi * 1.0 * t) ** 2
    return seamless(band(noise(3.0), 500, 4200) * turning * 0.7 + band(noise(3.0), 120, 700) * turning + grains(3.0, 1800, 7000, 260, 0.6), 0.8)
def loop_hospital_pharmacy_glass():
    t = times(9.0)
    return seamless(sum(np.sin(2 * np.pi * hertz(n) * t) * (0.5 + 0.5 * np.sin(2 * np.pi * r * t + k)) for k, (n, r) in enumerate(((60, 0.11), (67, 0.17), (72, 0.13), (76, 0.21), (79, 0.09)))), 1.5)


PEAKS = {"hospital_pharmacy_tick": 0.3, "loop_hospital_pharmacy_grind": 0.5, "loop_hospital_pharmacy_glass": 0.35, "hospital_pharmacy_card": 0.45}
for name, make in list(globals().items()):
    if name.startswith(("hospital_pharmacy_", "loop_hospital_pharmacy_")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
        save(name, make(), PEAKS.get(name, 0.6))
