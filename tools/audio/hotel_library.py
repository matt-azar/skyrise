#!/usr/bin/env python3
"""Makes the sounds of the hotel's library and barber shop, like sounds.py.

  tools/audio/hotel_library.py            Make whatever is missing
  tools/audio/hotel_library.py hotel_lib_bell   Make these again
"""
import sys

from synth import *


def hotel_lib_piece():
    return mix(0.25, (0, ring(720, WOOD, 0.12), 0.8), (0.003, decay(band(noise(0.05), 300, 2500), 0.02), 0.5))


def hotel_lib_tick():
    return mix(0.2, (0, ring(2600, WOOD, 0.08), 0.6), (0, decay(band(noise(0.03), 1500, 7000), 0.012), 0.6))


def key(pitch):
    return mix(0.22, (0, decay(band(noise(0.06), 900, 6500), 0.022), 0.9), (0.012, ring(pitch, METAL, 0.09), 0.28), (0.014, decay(sine(150, 0.08), 0.04), 0.8), (0.07, decay(band(noise(0.04), 600, 3000), 0.015), 0.25))


def hotel_lib_key_0():
    return key(1500)


def hotel_lib_key_1():
    return key(1720)


def hotel_lib_key_2():
    return key(1360)


def hotel_lib_bell():
    return ring(2350, BELL, 1.3)


def hotel_lib_return():
    clicks = [(i * 0.028, decay(band(noise(0.02), 1200, 6000), 0.01), 0.5 + 0.2 * dice.random()) for i in range(15)]
    return mix(0.75, *clicks, (0.46, decay(band(noise(0.12), 200, 2500), 0.06), 1.4), (0.46, ring(620, METAL, 0.2), 0.3))


def loop_hotel_lib_fire():
    n = 9.0
    x = band(noise(n), 60, 420) * 0.5 * (1 + 0.5 * band(noise(n), high=3) * 20) + band(noise(n), 700, 2400) * 0.06
    pops = [(dice.uniform(0, n - 0.2), decay(band(noise(0.07), 700, 7000), dice.uniform(0.006, 0.03)), dice.uniform(0.2, 1.0) ** 2) for _ in range(70)]
    return seamless(x + mix(n, *pops), 1.0)


def hotel_lib_log():
    return mix(0.9, (0, ring(230, WOOD, 0.25), 1), (0.12, ring(180, WOOD, 0.25), 0.7), *[(0.15 + 0.6 * dice.random(), decay(band(noise(0.06), 900, 7000), 0.02), 0.5) for _ in range(22)])


def loop_hotel_lib_roll():
    x = band(noise(2.6), 70, 500) * (1 + 0.6 * sine(5, 2.6)) + 0.1 * band(noise(2.6), 1500, 4000) * (sine(10, 2.6) > 0.6)
    return seamless(x, 0.5)


def hotel_lib_drawer():
    x = band(noise(0.42), 180, 1500) * np.linspace(0.4, 1, int(0.42 * RATE))
    return mix(0.6, (0, shape(x, 0.05, 0.06), 0.35), (0.4, ring(330, WOOD, 0.15), 0.9))


def hotel_lib_globe():
    x = band(noise(2.2), 250, 1100) * np.linspace(1, 0, int(2.2 * RATE)) ** 1.5
    return shape(x * (0.7 + 0.3 * sine(slide(9, 2, 2.2), 2.2)), 0.05, 0.3)


def hotel_lib_shelf():
    x = band(noise(2.2), 40, 260) * (0.8 + 0.4 * sine(7, 2.2))
    return mix(2.7, (0, decay(band(noise(0.08), 500, 3000), 0.03), 1.4), (0.25, shape(x, 0.3, 0.3), 1.0), (2.4, ring(110, WOOD, 0.25), 1.6))


def hotel_lib_tube():
    x = band(noise(1.5), 350, 2600) * np.sin(np.linspace(0, np.pi, int(1.5 * RATE))) ** 0.6
    whistle = sine(slide(420, 760, 1.5), 1.5) * 0.06 * np.sin(np.linspace(0, np.pi, int(1.5 * RATE)))
    return mix(2.1, (0, x * 0.6 + whistle, 1), (1.5, ring(420, METAL, 0.4), 0.8), (1.5, decay(band(noise(0.1), 100, 1200), 0.05), 1.0))


def hotel_lib_slot():
    return mix(0.6, (0, shape(band(noise(0.18), 1500, 7000), 0.02, 0.05), 0.4), (0.22, ring(900, METAL, 0.25), 0.6), (0.3, decay(band(noise(0.06), 200, 1500), 0.03), 0.8))


def hotel_lib_ratchet():
    return mix(0.6, *[(i * 0.055, mix(0.05, (0, ring(1100, METAL, 0.04), 0.5), (0, decay(band(noise(0.03), 700, 4500), 0.01), 0.8)), 1 - i * 0.05) for i in range(8)])


def hotel_lib_squeak():
    pitch = slide(700, 1150, 0.5) * (1 + 0.05 * sine(31, 0.5))
    return shape(sine(pitch, 0.5) * 0.25 + band(noise(0.5), 1500, 5000) * 0.35, 0.06, 0.12)


def hotel_lib_steam():
    return shape(band(noise(1.3), 2200, 9000) * np.linspace(1, 0.15, int(1.3 * RATE)), 0.03, 0.4)


def hotel_lib_sweep():
    return shape(band(noise(0.5), 900, 6500) * np.sin(np.linspace(0, np.pi, int(0.5 * RATE))), 0.05, 0.1)


def hotel_lib_dial():
    x = band(noise(0.7), 600, 3500) * 0.5 + sine(slide(2600, 500, 0.7) + 300 * sine(13, 0.7), 0.7) * 0.15
    return shape(x, 0.02, 0.1)


def wireless(x):
    """What a small wooden set does to music."""
    x = x / (np.max(np.abs(x)) + 1e-9)
    return np.tanh(band(x, 260, 3000) * 2.2) + band(noise(len(x) / RATE), 1200, 3000)[: len(x)] * 0.035


def loop_hotel_lib_band():
    """A slow foxtrot for clarinet, muted trumpet, piano and bass, made up here."""
    chords = [(48, 52, 55, 57), (57, 60, 64, 67), (50, 53, 57, 60), (55, 59, 62, 65), (48, 52, 55, 59), (53, 57, 60, 64), (50, 54, 57, 60), (55, 59, 62, 65)]
    tune = [(0, 76, 1.4, .7), (1.5, 74, .5, .6), (2, 72, 1, .7), (3, 69, 1, .6), (4, 72, 2.6, .7), (7, 71, .5, .5), (7.5, 72, .5, .5), (8, 74, 1.4, .7), (9.5, 72, .5, .6), (10, 69, 1, .7), (11, 65, 1, .6), (12, 67, 3, .7),
            (16, 79, 1.4, .8), (17.5, 76, .5, .6), (18, 74, 1, .7), (19, 71, 1, .6), (20, 72, 1.5, .7), (21.5, 74, .5, .6), (22, 76, 1.5, .7), (24, 74, .5, .7), (24.5, 78, .5, .6), (25, 81, 1.4, .7), (26.5, 78, .5, .6), (27, 74, 1, .6), (28, 79, 1, .7), (29, 77, 1, .6), (30, 74, 1.6, .6)]
    back = [(b + .5, c[2] + 12, .4, .35) for i, c in enumerate(chords) for b in (i * 4 + 1, i * 4 + 3)]
    comp = [(i * 4 + k, n + 12, .3, .45) for i, c in enumerate(chords) for k in (1, 3) for n in c[1:]]
    low = [(i * 4 + k, c[0] - 12 + (0 if k == 0 else 7), 1.5, .8) for i, c in enumerate(chords) for k in (0, 2)]
    x = play(clarinet, tune, 92, 32, .12) * .8 + play(muted_trumpet, back, 92, 32) * .5 + play(piano, comp, 92, 32) * .5 + play(bass, low, 92, 32) * .8
    return wireless(echo_loop(x, .9, .25))


def loop_hotel_lib_static():
    x = band(noise(5), 700, 3200) * (0.55 + 6 * np.abs(band(noise(5), high=1.5))) + 0.02 * sine(1240, 5) * (1 + sine(0.4, 5))
    return seamless(x + mix(5, *[(dice.uniform(0, 4.8), decay(noise(0.03), 0.008), 0.6) for _ in range(14)]), 0.6)


if __name__ == "__main__":
    made = {n: f for n, f in list(globals().items()) if n.startswith(("hotel_", "loop_hotel_")) and callable(f)}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
