#!/usr/bin/env python3
"""Makes the sounds of the Evenholm's entrance hall and its room locks.

  tools/audio/hotel_hall.py              Make whatever is missing
  tools/audio/hotel_hall.py hotel_bell   Make these again
"""
import sys

from synth import *


def hotel_unlock():
    key = [(0.02 * i, ring(3200 + 300 * i, METAL, 0.12), 0.18) for i in range(3)]
    return mix(0.75, *key, (0.12, decay(band(noise(0.05), 900, 5000), 0.02), 0.5), (0.3, ring(260, METAL, 0.25), 0.7),
               (0.31, decay(band(noise(0.12), 200, 1800), 0.05), 1), (0.5, ring(420, METAL, 0.15), 0.3))


def hotel_locked():
    knock = lambda f: mix(0.15, (0, ring(f, WOOD, 0.15), 0.8), (0, decay(band(noise(0.08), 250, 2200), 0.03), 1), (0, ring(900, METAL, 0.12), 0.15))
    return mix(0.6, (0.0, knock(190), 0.8), (0.11, knock(170), 1), (0.27, knock(185), 0.7))


def hotel_bell():
    return mix(2.6, (0, ring(2350, [(1, 1, 2.2), (2.01, 0.4, 1.2), (2.75, 0.35, 0.8), (5.4, 0.15, 0.25)], 2.6), 1), (0, decay(band(noise(0.03), 2000, 8000), 0.01), 0.5))


def hotel_key():
    return mix(0.5, *[(0.05 * i + 0.02 * dice.random(), ring(dice.uniform(2600, 5200), METAL, 0.2), 0.7 - 0.08 * i) for i in range(6)])


def hotel_drawer():
    slide_ = shape(band(noise(0.4), 180, 1500) * (0.7 + 0.3 * sine(23, 0.4)), 0.08, 0.1)
    return mix(0.6, (0, slide_, 0.6), (0.38, ring(210, WOOD, 0.15), 1.0))


def hotel_pen():
    x = silence(1.6)
    for i in range(13):
        n = dice.uniform(0.05, 0.12)
        x += mix(1.6, (i * 0.115, shape(band(noise(n), 2500, 8000), 0.02, 0.02), 0.4 + 0.6 * dice.random()))
    return x


def hotel_wind():
    clicks = [(turn * 0.62 + i * 0.045, ring(1500 + 200 * (i % 2), WOOD, 0.05), 0.8) for turn in range(3) for i in range(9)]
    return mix(2.0, *clicks)


def hotel_strike():
    return mix(3.4, (0, ring(196, [(1, 1, 3.0), (2.0, 0.6, 2.2), (2.99, 0.5, 1.4), (4.2, 0.3, 0.8), (5.4, 0.2, 0.4)], 3.4), 1),
               (0, decay(band(noise(0.05), 300, 2500), 0.02), 0.4))


def loop_hotel_tick():
    tick = lambda f: mix(0.2, (0, ring(f, WOOD, 0.1), 0.8), (0, decay(band(noise(0.03), 1500, 5000), 0.008), 0.6))
    return mix(2.0, (0.02, tick(620), 1), (1.02, tick(500), 0.8))


def hotel_coin():
    return mix(1.4, (0, ring(4100, METAL, 0.3), 0.35), (0.55, decay(sine(slide(420, 900, 0.09), 0.09), 0.07), 0.9),
               (0.55, decay(band(noise(0.25), 500, 3500), 0.12), 0.5), (0.72, decay(sine(slide(600, 1200, 0.06), 0.06), 0.05), 0.4))


def loop_hotel_fountain():
    x = band(noise(5), 900, 5200) * (0.35 + 1.4 * np.abs(band(noise(5), high=7)))
    for _ in range(90):
        f = dice.uniform(500, 1500)
        x += mix(5, (dice.uniform(0, 4.9), decay(sine(slide(f, f * 1.7, 0.05), 0.05), 0.04), dice.uniform(0.1, 0.4)))
    return seamless(x, 0.6)


def loop_hotel_fire():
    pops = band((dice.random(int(6 * RATE)) > 0.99985) * dice.random(int(6 * RATE)), 700, 5000) * 14
    return seamless(band(noise(6), 60, 420) * (0.6 + 1.5 * np.abs(band(noise(6), high=4))) + pops, 0.7)


def hotel_scale():
    return mix(1.6, (0, ring(140, METAL, 0.5), 0.6), (0.02, decay(band(noise(0.2), 150, 1200), 0.08), 0.8),
               *[(0.5 + i * 0.05, ring(1200, WOOD, 0.05), 0.5) for i in range(12)], (1.25, ring(1900, METAL, 0.3), 0.5))


def hotel_stand():
    squeak = sine(slide(900, 1150, 0.5) + 40 * sine(17, 0.5), 0.5) * 0.12
    return mix(1.1, (0, shape(band(noise(0.9), 300, 1800), 0.1, 0.5), 0.3), (0.1, shape(squeak, 0.15, 0.2), 1), (0.7, ring(700, METAL, 0.2), 0.2))


def hotel_case():
    return mix(0.5, (0, ring(2400, METAL, 0.12), 0.6), (0.07, ring(2650, METAL, 0.12), 0.6), (0.2, decay(band(noise(0.2), 120, 900), 0.08), 1))


def hotel_doorbell():
    chime = [(1, 1, 1.4), (2.0, 0.3, 0.7), (3.9, 0.2, 0.3)]
    return mix(1.9, (0, ring(660, chime, 1.6), 1), (0.42, ring(523, chime, 1.4), 1))


def hotel_umbrella():
    return mix(0.5, (0, decay(band(noise(0.4), 80, 1400), 0.12), 1), (0.05, shape(band(noise(0.25), 1500, 6000), 0.03, 0.15), 0.3))


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if name.startswith(("hotel_", "loop_hotel_")) and callable(made):
            if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
                save(name, made(), 0.4 if name.startswith("loop_") else 0.7)
                print("made", name)


if __name__ == "__main__":
    main()
