#!/usr/bin/env python3
"""Makes the sounds of the cathedral's transept: tools/audio/cathedral_transept.py"""
import numpy as np

from synth import BELL, GLASS, METAL, RATE, WOOD, band, decay, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times

dice = np.random.default_rng(1911)
name = "cathedral_transept_"


def swell(seconds, peak=0.5):
    t = np.linspace(0, 1, int(seconds * RATE))
    return np.sin(np.pi * t ** (np.log(0.5) / np.log(peak))) ** 2


# The pendulum
save(name + "pass", band(noise(1.6), 90, 420) * swell(1.6, 0.5) + 0.25 * band(noise(1.6), 500, 1500) * swell(1.6, 0.5) ** 3, 0.35)
save(name + "pin", room(mix(0.5, (0, ring(2350, METAL, 0.3), 0.7), (0.07, ring(2100, METAL, 0.2), 0.35), (0.12, ring(2500, METAL, 0.15), 0.18), (0, band(noise(0.02), 1800), 0.4)), 0.8, 0.2), 0.5)
save(name + "pins", room(mix(1.6, *[(0.02 + 0.03 * i + dice.uniform(0, 0.02), ring(2200 + dice.uniform(-250, 300), METAL, 0.2), 0.3) for i in range(40)]), 0.8, 0.2), 0.45)
save(name + "snap", mix(0.4, (0.0, decay(band(noise(0.05), 1500, 7000), 0.03), 1), (0.004, ring(520, WOOD, 0.2), 0.5), (0.02, decay(sine(slide(300, 120, 0.3), 0.3), 0.25), 0.4)), 0.6)
save(name + "singe", band(noise(2.2), 2200, 7500) * (0.3 + 0.7 * (dice.random(int(2.2 * RATE)) > 0.9985).astype(float).cumsum() % 2 * 0.4) * swell(2.2, 0.8), 0.18)
save(name + "tie", mix(0.7, *[(0.08 * i + dice.uniform(0, 0.03), decay(band(noise(0.07), 700, 3000), 0.05), dice.uniform(0.3, 0.8)) for i in range(7)]), 0.35)
save(name + "catch", mix(0.8, (0, band(noise(0.3), 200, 1200) * swell(0.3, 0.3), 0.7), (0.05, ring(210, METAL, 0.7), 0.25)), 0.4)

# The clock
tick = lambda f, l: mix(0.12, (0, ring(f, WOOD, 0.1), l), (0, decay(band(noise(0.02), 1500, 6000), 0.012), l * 0.7), (0.012, ring(f * 0.5, WOOD, 0.1), l * 0.5))
save("loop_" + name + "tick", mix(4.0, *[(i * 1.0 + 0.02, tick(310 if i % 2 else 380, 1.0 if i % 2 else 0.8), 1) for i in range(4)]), 0.3)
teeth = [(i * 0.11 + dice.uniform(0, 0.006), mix(0.1, (0, ring(700 + dice.uniform(-60, 60), METAL, 0.08), 0.5), (0, ring(190, WOOD, 0.09), 0.8)), dice.uniform(0.7, 1)) for i in range(18)]
grind = 0.05 * band(noise(1.98), 80, 400)
save("loop_" + name + "crank", mix(1.98, *teeth) + grind, 0.4)
save(name + "doors", mix(0.9, (0, band(noise(0.5), 200, 900) * swell(0.5, 0.6), 0.25), (0.5, ring(180, WOOD, 0.3), 1), (0.6, ring(230, WOOD, 0.3), 0.6)), 0.4)
save(name + "bell", room(ring(740, BELL, 2.2), 1.4, 0.3), 0.5)
save(name + "bell_last", room(ring(494, [(r, l, d * 1.6) for r, l, d in BELL], 3.6), 1.8, 0.35), 0.5)

# Rubbing a brass
def stroke(seconds):
    grain = band(noise(seconds), 900, 5200) * (0.6 + 0.4 * np.sign(sine(43, seconds)) * band(noise(seconds), None, 30) * 6).clip(0, 1.4)
    return grain * (0.45 + 0.55 * np.abs(sine(1.6, seconds)))
save("loop_" + name + "rub", seamless(stroke(3.5), 0.4), 0.28)
save(name + "paper", mix(1.1, *[(dice.uniform(0, 0.7), shape(band(noise(0.22), 900 + 900 * dice.random(), 8000) * swell(0.22, 0.3), 0.01, 0.05), dice.uniform(0.3, 0.9)) for _ in range(9)]), 0.4)

# The chapels
save(name + "match", mix(1.2, (0, band(noise(0.5), 1800, 9000) * np.exp(-times(0.5) * 7), 1), (0.12, band(noise(1.0), 300, 2200) * swell(1.0, 0.15) * 0.4, 1)), 0.35)
save(name + "puff", band(noise(0.35), 300, 2600) * swell(0.35, 0.25), 0.3)
rigging = 0.4 * sum(band(noise(3.0), f, f * 1.12) * swell(3.0, p) for f, p in ((310, 0.3), (470, 0.55), (640, 0.7)))
save(name + "creak", mix(3.0, (0, rigging, 1), (0.3, ring(1650, [(1, 1, 1.2), (2.4, 0.4, 0.6)], 1.4), 0.12), (1.5, ring(1650, [(1, 1, 1.0), (2.4, 0.4, 0.5)], 1.2), 0.07)), 0.3)
drop = lambda f, t: decay(sine(slide(f, f * 1.9, t), t), t, 0.004)
save(name + "float", room(mix(1.0, (0.1, drop(420, 0.12), 0.9), (0.24, drop(560, 0.1), 0.5), (0.37, drop(480, 0.09), 0.3), (0, band(noise(0.5), 600, 3000) * swell(0.5, 0.2), 0.16)), 0.6, 0.2), 0.4)
save(name + "glass_tap", room(ring(1900, GLASS, 0.5), 0.5, 0.15), 0.35)
save("loop_" + name + "sand", seamless(band(noise(4.0), 3500, 9000) * (0.8 + 0.2 * band(noise(4.0), None, 8) * 12).clip(0.4, 1.2), 0.6), 0.1)
save(name + "turn", mix(0.8, (0, ring(260, WOOD, 0.2), 0.6), (0.35, ring(200, WOOD, 0.3), 1), (0.35, ring(2100, GLASS, 0.3), 0.15)), 0.4)
save(name + "quill", mix(1.3, *[(0.13 * i + dice.uniform(0, 0.04), shape(band(noise(0.1), 2500, 8500), 0.02, 0.04), dice.uniform(0.3, 1)) for i in range(9)]), 0.22)

# Stone, wood and dough
clunk = lambda f: mix(0.4, (0, ring(f, [(1, 1, 0.1), (1.83, 0.6, 0.06), (3.4, 0.4, 0.04)], 0.3), 1), (0, decay(band(noise(0.1), 300, 2500), 0.06), 0.8))
save(name + "dough", mix(0.4, (0, band(noise(0.3), 80, 500) * swell(0.3, 0.2), 1), (0.12, band(noise(0.15), 500, 1500) * swell(0.15, 0.3), 0.2)), 0.45)
save(name + "crust", mix(0.9, *[(dice.uniform(0, 0.6), decay(band(noise(0.04), 900, 6000), 0.02), dice.uniform(0.2, 1)) for _ in range(38)]), 0.35)

# The listening booth
save(name + "curtain", mix(1.0, (0, band(noise(0.9), 600, 3500) * swell(0.9, 0.4), 0.5), *[(0.06 + i * 0.075, ring(1400 + 90 * dice.random(), METAL, 0.1), 0.18) for i in range(10)]), 0.3)
save(name + "settle", room(mix(1.8, (0.0, band(noise(0.6), 200, 1400) * swell(0.6, 0.4), 0.4), (0.55, ring(150, WOOD, 0.3), 0.8), (0.7, band(noise(0.4), 120, 700) * sine(62, 0.4) * swell(0.4, 0.5), 0.9), (1.05, band(noise(0.7), 400, 1800) * swell(0.7, 0.3), 0.16)), 0.4, 0.1), 0.3)
