#!/usr/bin/env python3
"""Makes the sounds of the Comet Diner's counter, booths and soda fountain.

  tools/audio/diner_counter.py            Makes the ones that are missing
  tools/audio/diner_counter.py diner_sip  Makes these again
"""
import sys

import numpy as np

from synth import *


def bubbles(seconds, rate, low, high, fade=0.03):
    out = silence(seconds)
    for start in np.sort(dice.uniform(0, seconds - 0.1, int(seconds * rate))):
        f, n = dice.uniform(low, high), dice.uniform(0.4, 1.4) * fade
        x = decay(sine(slide(f, f * dice.uniform(1.1, 1.5), n * 2), n * 2), n, 0.003)
        i = int(start * RATE)
        out[i:i + len(x)] += x[: len(out) - i] * dice.uniform(0.3, 1)
    return out


def tap(seconds, low, high, fade):
    return decay(band(noise(seconds), low, high), fade)


def crackle(seconds, rate, low=1500, high=8000, fade=0.006):
    return mix(seconds, *[(dice.uniform(0, seconds * 0.85), tap(0.03, low, high, fade), dice.uniform(0.2, 1)) for _ in range(int(rate * seconds))])


def diner_bite():
    crunch = crackle(0.2, 90, 500, 5000, 0.012)
    chew = [(0.32 + 0.24 * i, shape(band(noise(0.11), 250, 1500), 0.03, 0.06), 0.3 - 0.05 * i) for i in range(3)]
    return mix(1.1, (0, crunch, 1), (0, ring(210, WOOD, 0.12), 0.35), *chew)


def diner_sip():
    pull = shape(band(noise(0.4), 800, 3800) * (0.5 + 0.5 * np.sin(2 * np.pi * slide(20, 36, 0.4) * times(0.4))), 0.08, 0.1)
    return mix(0.8, (0, pull, 0.5), (0.5, decay(sine(slide(270, 130, 0.12), 0.12), 0.07), 0.9), (0.51, tap(0.08, 200, 900, 0.03), 0.6))


def loop_diner_counter_pour():
    return seamless(bubbles(4, 60, 500, 1500) * 0.7 + band(noise(4), 500, 3500) * 0.14, 0.4)


def loop_diner_counter_soda():
    return seamless(band(noise(3), 2200, 10000) * (0.7 + band(noise(3), high=20) * 2.5) + bubbles(3, 70, 700, 2400) * 0.4, 0.4)


def loop_diner_counter_mixer():
    t = times(3)
    f = 172 * (1 + 0.004 * np.sin(2 * np.pi * 2 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    motor = sum(np.sin(phase * k + k) / k ** 0.9 for k in (1, 2, 3, 4, 6, 8, 11)) * 0.3
    can = sum(np.sin(2 * np.pi * g * t) for g in (1240, 1867, 2630)) * 0.03 * (1 + np.sin(2 * np.pi * 28.67 * t))
    return seamless(motor + can + band(noise(3), 300, 2600) * 0.3 * (1 + 0.5 * np.sin(2 * np.pi * 9 * t)), 0.5)


def diner_counter_sit():
    return mix(0.8, (0, shape(band(noise(0.6), 200, 1300), 0.03, 0.5), 0.9), (0, ring(95, WOOD, 0.2), 0.7), (0.12, band(decay(sine(slide(640, 560, 0.15), 0.15), 0.08), 400, 2500), 0.12))


def diner_counter_spin():
    ticks = [(0.02 + 1.7 * (i / 26) ** 1.6, ring(1500 + 40 * (i % 3), METAL, 0.05), 0.35 * (1 - i / 30)) for i in range(26)]
    return mix(2.0, (0, shape(band(noise(1.9), 400, 1800), 0.05, 1.5), 0.22), *ticks)


def diner_counter_paper():
    return shape(crackle(0.45, 110, 1200, 7000, 0.012) + band(noise(0.45), 1500, 6000) * 0.12, 0.02, 0.15)


def diner_counter_napkin():
    return mix(0.45, (0, shape(band(noise(0.22), 1800, 9000) * np.linspace(0.3, 1, int(0.22 * RATE)), 0.03, 0.03), 0.8), (0.2, ring(1900, METAL, 0.2), 0.25))


def diner_counter_squirt():
    x = band(noise(0.5), 300, 2600) * (0.4 + 0.6 * (np.sin(2 * np.pi * slide(38, 17, 0.5) * times(0.5)) > 0.1))
    return shape(x, 0.03, 0.08)


def diner_counter_shake():
    return mix(0.8, *[(0.05 + 0.16 * i, shape(band(noise(0.12), 3500, 12000), 0.02, 0.07), 0.8) for i in range(4)])


def diner_counter_match():
    flare = shape(band(noise(0.9), 900, 7000) * np.exp(-times(0.9) * 3), 0.05, 0.3)
    return mix(1.2, (0, shape(band(noise(0.16), 2500, 9000), 0.02, 0.03), 0.6), (0.14, flare, 1), (0.3, crackle(0.7, 25), 0.25))


def diner_counter_set():
    return mix(0.45, (0, ring(1650, GLASS, 0.35), 0.4), (0, ring(400, WOOD, 0.2), 0.9), (0.03, ring(2250, GLASS, 0.2), 0.12))


def diner_counter_coins():
    return room(mix(0.7, *[(at, ring(f, METAL, 0.3), a) for at, f, a in ((0, 3100, 0.7), (0.07, 3900, 0.6), (0.16, 2800, 0.7), (0.21, 4300, 0.4), (0.3, 3500, 0.3))]), 0.2, 0.08)


def diner_counter_ding():
    return room(ring(2093, BELL, 1.4), 0.5, 0.15)


def diner_counter_fork():
    return mix(0.6, *[(at, ring(f, GLASS, 0.3), a) for at, f, a in ((0, 2900, 0.7), (0.13, 3300, 0.4), (0.3, 2700, 0.5))])


def diner_counter_lid():
    return room(mix(0.9, (0, ring(1350, GLASS, 0.8), 0.7), (0.02, ring(2650, GLASS, 0.5), 0.3), (0, tap(0.05, 800, 5000, 0.015), 0.4)), 0.3, 0.1)


def diner_counter_puff():
    return mix(0.4, (0, shape(band(noise(0.13), 500, 5000), 0.01, 0.08), 1), (0.09, decay(sine(slide(900, 1500, 0.06), 0.06), 0.03), 0.2))


def diner_counter_click():
    return mix(0.12, (0, ring(1700, METAL, 0.06), 0.5), (0, tap(0.02, 1500, 8000, 0.006), 0.9))


def diner_counter_crank():
    ticks = [(0.04 + 0.075 * i, mix(0.06, (0, ring(820 + 60 * (i % 2), METAL, 0.05), 0.5), (0, tap(0.03, 900, 6000, 0.01), 0.8)), 0.8) for i in range(12)]
    return mix(1.1, (0, shape(band(noise(0.95), 200, 1200), 0.1, 0.1), 0.18), *ticks)


def diner_counter_gum():
    knocks = [(at, ring(f, WOOD, 0.1), a) for at, f, a in ((0, 900, 0.6), (0.09, 1100, 0.5), (0.2, 800, 0.8), (0.36, 1300, 0.9), (0.46, 1250, 0.5), (0.53, 1280, 0.3))]
    return mix(0.8, *knocks, (0.36, ring(1500, METAL, 0.25), 0.25))


def diner_counter_cloth():
    return shape(band(noise(0.5), 250, 2200) * (0.6 + 0.4 * np.sin(2 * np.pi * 5 * times(0.5))), 0.1, 0.25)


def diner_counter_pour():
    x = bubbles(1.5, 70, 450, 1300) * np.linspace(1, 0.8, int(1.5 * RATE)) + band(noise(1.5), 500, 3500) * 0.14
    return shape(x, 0.05, 0.25)


def diner_counter_slide():
    return mix(0.8, (0, shape(band(noise(0.52), 350, 2400) * (0.8 + 0.2 * np.sin(2 * np.pi * 31 * times(0.52))), 0.06, 0.08), 0.5), (0.5, ring(900, GLASS, 0.2), 0.5), (0.5, ring(260, WOOD, 0.15), 0.8))


def diner_counter_cut():
    return mix(0.8, (0, crackle(0.22, 100, 900, 5000, 0.01), 0.9), (0.2, shape(band(noise(0.15), 300, 1500), 0.02, 0.08), 0.4), (0.38, ring(2400, METAL, 0.3), 0.3), (0.5, ring(1900, GLASS, 0.25), 0.35))


def diner_counter_till():
    clunk = mix(0.3, (0, ring(180, WOOD, 0.2), 1), (0, tap(0.06, 300, 3500, 0.02), 0.8))
    coins = mix(0.4, *[(dice.uniform(0, 0.25), ring(dice.uniform(2800, 4600), METAL, 0.2), 0.25) for _ in range(7)])
    return room(mix(1.9, (0, clunk, 0.8), (0.09, ring(2349, BELL, 1.7), 1.0), (0.12, shape(band(noise(0.22), 250, 1600), 0.03, 0.05), 0.4), (0.33, clunk, 0.6), (0.34, coins, 0.8)), 0.5, 0.12)


def diner_counter_drawer():
    return mix(0.55, (0, shape(band(noise(0.25), 250, 1700), 0.04, 0.04), 0.4), (0.24, ring(170, WOOD, 0.25), 1), (0.24, ring(1100, METAL, 0.25), 0.35))


def diner_counter_key():
    return mix(0.28, (0, tap(0.03, 700, 5000, 0.01), 0.9), (0.0, ring(520, WOOD, 0.08), 0.8), (0.05, ring(1500, METAL, 0.12), 0.25), (0.11, tap(0.02, 1200, 6000, 0.007), 0.35))


def diner_counter_pencil():
    return mix(0.7, *[(0.03 + i * 0.075 + dice.uniform(0, 0.02), shape(band(noise(0.055), 2200, 7500), 0.012, 0.025), dice.uniform(0.5, 1)) for i in range(8)])


def diner_counter_tear():
    return shape(crackle(0.3, 260, 1500, 9000, 0.008) + band(noise(0.3), 2000, 9000) * 0.3, 0.01, 0.06)


def diner_counter_spike():
    return mix(0.35, (0, tap(0.05, 900, 7000, 0.015), 1), (0.03, shape(band(noise(0.1), 1800, 6000), 0.01, 0.05), 0.4), (0.05, ring(1300, METAL, 0.2), 0.25))


def diner_counter_pump():
    squish = shape(band(noise(0.28), 250, 1700) * (0.5 + 0.5 * np.sin(2 * np.pi * slide(12, 26, 0.28) * times(0.28))), 0.03, 0.08)
    return mix(0.65, (0, ring(700, METAL, 0.12), 0.25), (0.02, squish, 0.8), (0.27, decay(sine(slide(300, 190, 0.1), 0.1), 0.06), 0.6), (0.42, ring(900, METAL, 0.12), 0.25))


def diner_counter_dip():
    return shape(band(noise(0.42), 500, 3200) * np.linspace(0.4, 1, int(0.42 * RATE)) * (0.8 + 0.2 * np.sin(2 * np.pi * 23 * times(0.42))), 0.08, 0.08)


def diner_counter_plop():
    return mix(0.35, (0, decay(sine(slide(210, 480, 0.12), 0.12), 0.07, 0.006), 1), (0, tap(0.08, 250, 1500, 0.03), 0.6), (0.09, decay(sine(slide(420, 700, 0.06), 0.06), 0.03), 0.35))


def diner_counter_ice():
    return mix(0.5, *[(at, ring(f, GLASS, 0.25), a) for at, f, a in ((0, 2500, 0.8), (0.05, 3100, 0.5), (0.13, 2700, 0.35))], (0, tap(0.03, 1500, 7000, 0.01), 0.6))


def diner_counter_cream():
    return shape(band(noise(0.55), 1500, 9000) * (0.7 + 0.3 * np.sin(2 * np.pi * slide(60, 34, 0.55) * times(0.55))), 0.02, 0.12)


def diner_counter_dump():
    return shape(bubbles(0.9, 80, 250, 900) * 0.6 + band(noise(0.9), 300, 2600) * np.exp(-times(0.9) * 4) * 0.8, 0.02, 0.3)


def diner_counter_rattle():
    return mix(0.6, *[(0.045 * i, ring(dice.uniform(900, 1500), METAL, 0.12), dice.uniform(0.4, 0.9)) for i in range(10)], (0, tap(0.4, 700, 5000, 0.2), 0.4))


QUIET = {"loop_diner_counter_pour": 0.45, "loop_diner_counter_soda": 0.4, "loop_diner_counter_mixer": 0.5}


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if callable(made) and "diner_" in name]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
