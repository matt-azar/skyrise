#!/usr/bin/env python3
"""Makes Katydid's sounds: art/sounds/moon_lander_*.ogg and loop_moon_lander_*.ogg.

  tools/audio/moon_lander.py [name...]

The engine is heard through the soles of the boots, so it is nearly all low.
"""
import sys

from synth import *


def thump(pitch, seconds): return decay(sine(slide(pitch * 1.8, pitch * 0.7, seconds, 0.4), seconds), seconds * 0.7)


def engine():
    n = 6.0
    t = times(n)
    low = band(noise(n), 24, 95) * 2.6 + band(noise(n), 90, 260) * 0.7
    hiss = band(noise(n), 500, 2200) * 0.05
    return seamless((low + hiss) * (1 + 0.12 * np.sin(2 * np.pi * 7 * t)) + 0.16 * np.sin(2 * np.pi * 47 * t), 0.8)


def fans():
    n = 5.0
    t = times(n)
    whine = sum(a * np.sin(2 * np.pi * f * t + f) for f, a in ((118, 0.4), (236, 0.22), (400, 0.16), (800, 0.05)))
    return seamless(whine * 0.35 + band(noise(n), 200, 1800) * 0.35, 0.8)


def puff(): return mix(0.4, (0, shape(band(noise(0.16), 60, 900), 0.002, 0.11), 1.0), (0, thump(75, 0.12), 0.8))
def touchdown():
    creak = shape(band(noise(0.9), 150, 700) * (np.sin(2 * np.pi * np.cumsum(slide(16, 6, 0.9)) / RATE) > 0.6), 0.02, 0.5)
    return mix(1.8, (0, thump(42, 0.6), 1.5), (0.02, ring(170, METAL, 0.7), 0.25), (0.12, creak, 0.5), (0.5, ring(420, METAL, 0.4), 0.08))
def contact(): return mix(0.75, (0, shape(np.sign(sine(620, 0.6)) * 0.5 + sine(620, 0.6), 0.004, 0.02), 0.5))
def alarm(): return mix(1.7, *[(i * 0.4, shape(band(np.sign(sine(1500 if i % 2 else 750, 0.36)), 300, 3500), 0.004, 0.02), 0.5) for i in range(4)])
def rung(): return mix(0.3, (0, thump(130, 0.09), 0.7), (0, ring(640, METAL, 0.2), 0.22))
def hatch(): return mix(1.1, (0, shape(band(noise(0.5), 200, 900), 0.1, 0.2), 0.3), (0.5, thump(80, 0.25), 1.2), (0.52, ring(260, METAL, 0.4), 0.35), (0.8, ring(900, METAL, 0.15), 0.2))
def switch(): return mix(0.12, (0, ring(1500, METAL, 0.06), 0.4), (0.01, thump(300, 0.04), 0.7))
def ignition(): return mix(1.4, (0, thump(55, 0.5), 1.2), (0.05, shape(band(noise(1.2), 30, 300), 0.08, 1.0), 1.0))
def stop(): return mix(1.2, (0, shape(band(noise(0.9), 25, 200) * np.linspace(1, 0, int(0.9 * RATE)) ** 2, 0.01, 0.5), 1.0), (0.25, ring(330, METAL, 0.5), 0.1), (0.6, ring(410, METAL, 0.4), 0.06))


SOUNDS = dict(loop_engine=engine, loop_fans=fans, puff=puff, touchdown=touchdown, contact=contact, alarm=alarm, rung=rung, hatch=hatch, switch=switch, ignition=ignition, stop=stop)
for name, make in SOUNDS.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    loops = name.startswith("loop_")
    save(("loop_moon_lander_" + name[5:]) if loops else "moon_lander_" + name, make(), 0.6 if loops else 0.75, 1)
