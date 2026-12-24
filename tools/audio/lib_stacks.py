#!/usr/bin/env python3
"""Makes the sounds of the Lanthorn Library's iron stacks: tools/audio/lib_stacks.py"""
import numpy as np
from synth import BELL, GLASS, METAL, RATE, WOOD, band, decay, dice, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times

CLICK = [(1, 1, 0.018), (2.3, 0.5, 0.01), (4.1, 0.25, 0.006)]
IRON = [(1, 1, 0.5), (1.71, 0.6, 0.4), (2.37, 0.5, 0.28), (3.62, 0.35, 0.2), (5.2, 0.2, 0.1)]


def click(pitch, loud=1.0):
    return decay(ring(pitch, CLICK, 0.06), 0.03) * loud


def timers():
    save("lib_stacks_wind", mix(1.0, *[(0.055 * i, click(1300 + 70 * (i % 2)), 0.6) for i in range(12)], (0, shape(band(noise(0.7), 250, 1100), 0.05, 0.2), 0.08), (0.72, click(620), 0.8)), 0.45)
    beats = []
    for i in range(16): # Eight seconds, a shade uneven
        beats.append((0.5 * i + 0.04 + (0.012 if i % 2 else 0), click(2300 if i % 2 else 1950), 0.6 + 0.1 * dice.random()))
    x = mix(8.0, *beats, (0, shape(band(noise(8.0), 900, 2500), 0.5, 0.5), 0.004))
    save("loop_lib_stacks_tick", x, 0.35)
    save("lib_stacks_ding", room(mix(1.2, (0, ring(2350, BELL, 1.2), 0.8), (0, click(900), 0.5)), 0.6, 0.15), 0.4)
    save("lib_stacks_bulb_on", mix(0.6, (0, click(1500), 0.6), (0.02, ring(3150, GLASS, 0.5), 0.28), (0.03, shape(sine(120, 0.4), 0.02, 0.35), 0.1)), 0.4)
    save("lib_stacks_bulb_off", mix(0.5, (0, click(1050), 0.7), (0.015, ring(2300, GLASS, 0.4), 0.14)), 0.35)


def presses():
    n = 6.0
    t = times(n)
    roll = band(noise(n), 40, 260) * (1 + 0.35 * np.sin(2 * np.pi * 3 * t))
    squeal = sine(740 + 26 * np.sin(2 * np.pi * t / 1.5) + 9 * np.sin(2 * np.pi * 7 * t), n) * np.clip(np.sin(2 * np.pi * t / 3.0), 0, 1) ** 4
    teeth = [(0.12 * i, decay(ring(410 + 30 * (i % 3), IRON, 0.12), 0.05), 0.16) for i in range(int(n / 0.12))]
    x = mix(n, (0, roll / np.max(np.abs(roll)), 0.8), (0, squeal, 0.05), *teeth)
    save("loop_lib_stacks_press", seamless(room(x, 0.7, 0.25, 2500, tail=False), 1.5), 0.55)
    save("lib_stacks_clank", room(mix(0.9, (0, decay(ring(210, IRON, 0.8), 0.5), 0.9), (0.004, decay(band(noise(0.1), 200, 3000), 0.04), 0.7), (0.09, decay(ring(330, IRON, 0.5), 0.2), 0.25)), 0.9, 0.3, 3000), 0.6)


def lift():
    save("lib_stacks_bell", room(mix(1.6, (0, ring(1480, BELL, 1.6), 0.9), (0.09, ring(1480, BELL, 1.2), 0.5), (0.2, ring(1480, BELL, 1.2), 0.35)), 0.9, 0.2), 0.5)
    n = 5.0
    t = times(n)
    rub = band(noise(n), 160, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 2 * t))
    knocks = [(0.5 * i + 0.1, decay(ring(150 + 12 * (i % 3), WOOD, 0.3), 0.14), 0.5) for i in range(10)]
    pulley = sine(1160 + 60 * np.sin(2 * np.pi * 2 * t), n) * np.clip(np.sin(2 * np.pi * 1 * t), 0, 1) ** 8
    save("loop_lib_stacks_lift", seamless(mix(n, (0, rub, 0.5), *knocks, (0, pulley, 0.035)), 1.0), 0.45)
    save("lib_stacks_rope", mix(0.9, (0, shape(band(noise(0.5), 300, 2600), 0.03, 0.2), 0.6), (0.3, decay(ring(480, IRON, 0.4), 0.15), 0.3), (0.42, decay(ring(130, WOOD, 0.4), 0.18), 0.7)), 0.45)
    save("lib_stacks_stamp", mix(0.45, (0, click(700), 0.35), (0.05, decay(ring(92, WOOD, 0.35), 0.2), 1), (0.05, decay(band(noise(0.12), 120, 1600), 0.05), 0.8), (0.17, click(900), 0.2)), 0.6)


def steps():
    for i in range(4): # Hard soles on glass and iron, one floor up
        pitch = (152, 146, 158, 149)[i]
        heel = decay(ring(pitch, IRON, 0.7), 0.35) * 0.7 + decay(band(noise(0.7), 60, 420), 0.09) * 1.2
        toe = decay(ring(pitch * 1.5, IRON, 0.4), 0.16) * 0.3 + decay(band(noise(0.4), 80, 600), 0.05) * 0.5
        x = mix(1.0, (0, heel, 1), (0.13 + 0.01 * i, toe, 0.8), (0.03, ring(1900 + 60 * i, GLASS, 0.3), 0.03))
        save(f"lib_stacks_step_{i}", room(band(x, None, 1500), 1.3, 0.5, 1200), 0.6)


def corner():
    save("lib_stacks_tube", shape(band(noise(0.7), 700, 1800) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE))) + 0.25 * sine(1180, 0.7) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE))) ** 3, 0.03, 0.2), 0.35)
    breath = band(noise(2.4), 350, 1500) * np.sin(np.linspace(0, np.pi, int(2.4 * RATE))) ** 2
    save("lib_stacks_breath", room(breath * (1 + 0.3 * np.sin(2 * np.pi * 0.9 * times(2.4))), 0.3, 0.3, 1500), 0.3)
    hiss = band(noise(5.0), 500, 3500) * (1 + 0.08 * np.sin(2 * np.pi * 11 * times(5.0)))
    save("loop_lib_stacks_gas", seamless(hiss, 1.0), 0.3)
    t = times(5.0)
    tone = sine(2010 + 18 * np.sin(2 * np.pi * 6 * t) + 25 * np.sin(2 * np.pi * 0.5 * t), 5.0) + 0.4 * sine(2520 + 14 * np.sin(2 * np.pi * 7 * t), 5.0)
    save("loop_lib_stacks_whistle", seamless(tone * 0.6 + band(noise(5.0), 1500, 5000) * 0.25, 1.0), 0.35)
    save("lib_stacks_snap", mix(0.35, (0, decay(band(noise(0.08), 900, 9000), 0.015), 1), (0, decay(ring(620, WOOD, 0.2), 0.06), 0.9), (0.02, ring(2700, METAL, 0.2), 0.12)), 0.6)
    blind = mix(1.1, (0, shape(band(noise(0.95), 250, 2200), 0.05, 0.3), 0.4), *[(0.05 * i, click(800 + 25 * i, 0.4), 0.3) for i in range(18)], (0.95, decay(ring(190, WOOD, 0.2), 0.1), 0.7))
    save("lib_stacks_blind", blind, 0.45)
    save("lib_stacks_kick", mix(0.9, (0, decay(ring(178, IRON, 0.6), 0.25), 0.9), (0, decay(band(noise(0.1), 100, 1500), 0.04), 0.6), (0.05, shape(band(noise(0.7), 120, 700), 0.05, 0.5), 0.3)), 0.5)
    rub = band(noise(3.0), 900, 4200) * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * times(3.0)))
    save("loop_lib_stacks_finger", seamless(rub, 0.8), 0.25)


def long_range():
    """The hum of a great many bulbs, and a room much larger than the room."""
    n = 16.0
    t = times(n)
    hum = sum(sine(120 * k, n, k) / k ** 1.6 for k in range(1, 7)) * (1 + 0.1 * np.sin(2 * np.pi * t / 8))
    air = band(noise(n), 60, 340)
    far = mix(n, (3.0, decay(ring(148, IRON, 1.2), 0.5), 0.1), (11.0, decay(ring(131, IRON, 1.2), 0.6), 0.07))
    save("loop_lib_stacks_long", seamless(hum * 0.12 + air / np.max(np.abs(air)) * 0.35 + room(far, 3.5, 1.2, 900, tail=False), 2.0), 0.35)


if __name__ == "__main__":
    for make in (timers, presses, lift, steps, corner, long_range):
        make()
